#!/usr/bin/env bash
# StockCheck performance baseline runner (no source-code changes required).
# Step-by-step setup for Windows + WSL: scripts/bench/README.md
#
# Runs on Linux or WSL (not Git Bash). Requires: JDK 25, curl, psql, awk, the built jar, and a
# DEDICATED benchmark PostgreSQL 17 started with pg_stat_statements, for example:
#   docker run -d --name sc-bench -p 5435:5432 -e POSTGRES_DB=stockcheck -e POSTGRES_USER=stockcheck \
#     -e POSTGRES_PASSWORD=stockcheck postgres:17 -c shared_preload_libraries=pg_stat_statements
#
# Modes (BENCH_MODE):
#   migrate   create pg_stat_statements, start the app once so Flyway creates the schema, then stop
#   seed      load stockcheck-bench-seed.sql into BENCH_PSQL_URL (needs BENCH_BCRYPT_HASH)
#   startup   5 cold starts without JFR, Hibernate statistics or DEBUG logs; prints the median
#   full      (default) startup with profiling, optional photo upload, endpoint series,
#             PDF report, load test
#
# Required environment (never commit real values):
#   BENCH_JAR           path to backend/build/libs/backend-0.0.1-SNAPSHOT.jar
#   BENCH_DB_URL        jdbc:postgresql://localhost:5435/stockcheck
#   BENCH_DB_USER, BENCH_DB_PASSWORD
#   BENCH_PSQL_URL      postgresql://stockcheck:...@localhost:5435/stockcheck  (same DB, for psql)
#   BENCH_USER          login to benchmark with (seed: u1_1 = owner of the large business)
#   BENCH_PASSWORD      that user's benchmark password
#   JWT_SECRET          any 64-hex-char value generated for the benchmark
#   BENCH_BCRYPT_HASH   seed mode only: bcrypt hash of BENCH_PASSWORD
# Optional:
#   BENCH_RUNS (default 30), BENCH_WARMUP (default 10), BENCH_PORT (default 8089)
#   BENCH_PDF_RUNS (default 5)            timed runs of the PDF report
#   BENCH_STARTUP_RUNS (default 5)        runs in startup mode
#   BENCH_LOAD_SECONDS (default 30), BENCH_LOAD_CLIENTS (default 20), BENCH_LOAD_TOOL (oha|hey|curl)
#   BENCH_PHOTOS=N                        upload N generated JPEGs (~2-3 MB) before the measurements;
#                                         needs SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY,
#                                         SUPABASE_STORAGE_BUCKET of a benchmark-only Supabase project
#                                         and BENCH_SUPABASE_CONFIRM=benchmark-project
#   BENCH_JAVA_OPTS                       extra JVM flags, e.g. "-XX:MaxRAMPercentage=75"
set -euo pipefail

MODE=${BENCH_MODE:-full}
SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
RUNS=${BENCH_RUNS:-30}; WARMUP=${BENCH_WARMUP:-10}; PORT=${BENCH_PORT:-8089}
PDF_RUNS=${BENCH_PDF_RUNS:-5}; STARTUP_RUNS=${BENCH_STARTUP_RUNS:-5}
LOAD_SECONDS=${BENCH_LOAD_SECONDS:-30}; LOAD_CLIENTS=${BENCH_LOAD_CLIENTS:-20}
PHOTOS=${BENCH_PHOTOS:-0}
BASE="http://localhost:$PORT"
PID=""; SAMPLER_PID=""; AUTH=""; ANY_FAIL=0
read -r -a JAVA_OPTS <<< "${BENCH_JAVA_OPTS:-}"

die() { echo "ERROR: $*" >&2; exit 2; }
require() { local v; for v in "$@"; do [ -n "${!v:-}" ] || die "$v is not set"; done; }

# ---------- Guard: never run against Supabase (production database) ----------
refuse_supabase() {
  local name value
  for name in BENCH_DB_URL BENCH_PSQL_URL; do
    value=$(printf '%s' "${!name:-}" | tr '[:upper:]' '[:lower:]')
    case "$value" in
      *supabase.com*|*supabase.co*|*pooler.supabase*)
        die "$name points to a Supabase host. This script only runs against a dedicated local benchmark database." ;;
    esac
  done
}
refuse_supabase

# ---------- App lifecycle ----------
cleanup() {
  stop_sampler
  terminate_app
}
# SIGTERM, then up to 60 s for the JVM to exit (and finish the JFR recording); a JVM that
# hit OutOfMemoryError may ignore SIGTERM, so fall back to SIGKILL instead of hanging.
terminate_app() {
  [ -n "$PID" ] || return 0
  kill "$PID" 2>/dev/null || true
  local i
  for i in $(seq 1 60); do kill -0 "$PID" 2>/dev/null || break; sleep 1; done
  if kill -0 "$PID" 2>/dev/null; then
    echo "app did not stop within 60 s, sending SIGKILL (run.jfr may be incomplete)" >&2
    kill -9 "$PID" 2>/dev/null || true
  fi
  wait "$PID" 2>/dev/null || true
}
trap cleanup EXIT

# $1: full (JFR, GC log, Hibernate statistics, DEBUG logs) | lean (none of these); $2: log file
start_app() {
  local profile=$1 log=$2 jvm_extra=() app_extra=()
  if [ "$profile" = full ]; then
    # SupabaseStorageService at DEBUG: its per-request "Supabase Storage URI" line is counted
    # below, whatever level the class logs it at by default.
    jvm_extra=("-Xlog:gc*:file=$OUT/gc.log:time,uptime"
               "-XX:StartFlightRecording=filename=$OUT/run.jfr,settings=profile")
    app_extra=(--spring.jpa.properties.hibernate.generate_statistics=true
               --logging.level.org.hibernate.session.metrics=DEBUG
               --logging.level.org.flywaydb=INFO
               --logging.level.com.zaxxer.hikari=DEBUG
               --logging.level.com.stockcheck.backend.storage.SupabaseStorageService=DEBUG)
  fi
  DB_URL="$BENCH_DB_URL" DB_USERNAME="$BENCH_DB_USER" DB_PASSWORD="$BENCH_DB_PASSWORD" PORT="$PORT" \
    java "${JAVA_OPTS[@]}" "${jvm_extra[@]}" -jar "$BENCH_JAR" \
      --management.endpoints.web.exposure.include=health,metrics "${app_extra[@]}" \
      > "$log" 2>&1 &
  PID=$!
}

wait_healthy() {
  local log=$1 deadline=$((SECONDS + 300))
  until curl -sf "$BASE/actuator/health" >/dev/null 2>&1; do
    kill -0 "$PID" 2>/dev/null || { echo "app exited, see $log" >&2; PID=""; exit 1; }
    [ "$SECONDS" -lt "$deadline" ] || { echo "app not healthy after 300 s, see $log" >&2; exit 1; }
    sleep 0.1
  done
}

stop_app() {
  terminate_app
  PID=""
}

now_ms() { date +%s%3N; }
median() { sort -g | awk '{v[NR]=$1} END{if (NR==0) {print "n/a"} else if (NR%2) {print v[(NR+1)/2]} else {print (v[NR/2]+v[NR/2+1])/2}}'; }

# ---------- Metric sampling (peak values while something runs) ----------
metric() { curl -sf -H "$AUTH" "$BASE/actuator/metrics/$1${2:+?tag=$2}" | sed -n 's/.*"statistic":"VALUE","value":\([0-9.eE+-]*\).*/\1/p'; }
start_sampler() { # $1 metric, $2 tag (may be empty), $3 output file
  : > "$3"; touch "$OUT/.sampling"
  # one value per line (sed keeps the missing trailing newline of the JSON response)
  ( while [ -f "$OUT/.sampling" ]; do
      v=$(metric "$1" "$2" 2>/dev/null || true); if [ -n "$v" ]; then echo "$v" >> "$3"; fi; sleep 0.25
    done ) &
  SAMPLER_PID=$!
}
stop_sampler() {
  [ -n "$SAMPLER_PID" ] || return 0
  rm -f "$OUT/.sampling"; wait "$SAMPLER_PID" 2>/dev/null || true; SAMPLER_PID=""
}
max_of() { grep -E '^[0-9]' "$1" | sort -g | tail -1 || true; }
to_mb() { awk -v b="${1:-0}" 'BEGIN{ if (b == "") print "n/a"; else printf "%.0f", b/1048576 }'; }

# ---------- Modes ----------
case "$MODE" in
  seed)
    require BENCH_PSQL_URL BENCH_BCRYPT_HASH
    echo "Seeding $(printf '%s' "$BENCH_PSQL_URL" | sed -E 's#//[^@/]*@#//***@#') ..."
    psql "$BENCH_PSQL_URL" -v ON_ERROR_STOP=1 -v bench_hash="$BENCH_BCRYPT_HASH" -f "$SCRIPT_DIR/stockcheck-bench-seed.sql"
    exit 0 ;;
  migrate|startup|full) ;;
  *) die "unknown BENCH_MODE=$MODE (migrate|seed|startup|full)" ;;
esac

require BENCH_JAR BENCH_DB_URL BENCH_DB_USER BENCH_DB_PASSWORD JWT_SECRET
export JWT_SECRET
OUT=bench-$MODE-$(date +%Y%m%d-%H%M%S); mkdir -p "$OUT"
echo "Results in $OUT"

if [ "$MODE" = migrate ]; then
  require BENCH_PSQL_URL
  # pg_stat_statements must also be created in the database (the server flag alone only loads the library)
  psql "$BENCH_PSQL_URL" -qc "create extension if not exists pg_stat_statements"
  start_app lean "$OUT/app.log"; wait_healthy "$OUT/app.log"
  grep -E 'Successfully (validated|applied) [0-9]+ migration|Schema .* is up to date' "$OUT/app.log" || true
  stop_app; echo "Schema ready."; exit 0
fi

if [ "$MODE" = startup ]; then
  printf "%-4s %16s %18s\n" run wall_ms_to_health spring_started_s | tee "$OUT/startup.txt"
  : > "$OUT/.wall"; : > "$OUT/.spring"
  for i in $(seq "$STARTUP_RUNS"); do
    log="$OUT/startup-$i.log"; t0=$(now_ms)
    start_app lean "$log"; wait_healthy "$log"; t1=$(now_ms)
    started=$(grep -oE 'Started BackendApplication in [0-9.]+' "$log" | awk '{print $NF}' || true)
    stop_app
    echo "$((t1 - t0))" >> "$OUT/.wall"; [ -n "$started" ] && echo "$started" >> "$OUT/.spring"
    printf "%-4s %16s %18s\n" "$i" "$((t1 - t0))" "${started:-n/a}" | tee -a "$OUT/startup.txt"
  done
  printf "%-4s %16s %18s\n" median "$(median < "$OUT/.wall")" "$(median < "$OUT/.spring")" | tee -a "$OUT/startup.txt"
  rm -f "$OUT/.wall" "$OUT/.spring"; exit 0
fi

# ================= full mode =================
require BENCH_PSQL_URL BENCH_USER BENCH_PASSWORD
LOG="$OUT/app.log"

# ---------- 0. Environment fingerprint ----------
{
  echo "date: $(date -Is)"; uname -a; java -version 2>&1 | head -1
  echo "cpus: $(nproc 2>/dev/null || echo ?)"; free -m 2>/dev/null | sed -n 2p || true
  psql "$BENCH_PSQL_URL" -Atc "select 'postgres: '||version()"
  psql "$BENCH_PSQL_URL" -Atc "select 'rows sales='||(select count(*) from sales)||' sale_items='||(select count(*) from sale_items)||' products='||(select count(*) from products)||' with_photo='||(select count(*) from products where image_path is not null)||' stock_movements='||(select count(*) from stock_movements)||' audit_logs='||(select count(*) from audit_logs)||' expenses='||(select count(*) from expenses)" 2>/dev/null || echo "rows: (schema not created yet)"
} | tee "$OUT/environment.txt"

# ---------- 1. Startup with profiling ----------
T0=$(now_ms); start_app full "$LOG"; wait_healthy "$LOG"; T1=$(now_ms)
CPU_TICKS=$(awk '{print $14+$15}' "/proc/$PID/stat" 2>/dev/null || echo "")
HZ=$(getconf CLK_TCK 2>/dev/null || echo 100)
{
  echo "wall_ms_launch_to_health_up: $((T1 - T0))"
  grep -o 'Started BackendApplication in [0-9.]* seconds (process running for [0-9.]*)' "$LOG" || true
  grep -o 'Root WebApplicationContext: initialization completed in [0-9]* ms' "$LOG" || true
  grep -E 'Successfully (validated|applied) [0-9]+ migration' "$LOG" || true
  grep -E 'HikariPool-1 - (Starting|Start completed|Added connection)' "$LOG" | head -3 || true
  if [ -n "$CPU_TICKS" ]; then echo "cpu_seconds_until_ready: $(awk -v t="$CPU_TICKS" -v h="$HZ" 'BEGIN{printf "%.2f", t/h}')"; fi
} | tee "$OUT/startup.txt"

# ---------- auth ----------
TOKEN=$(curl -sf -H 'Content-Type: application/json' \
  -d "{\"username\":\"$BENCH_USER\",\"password\":\"$BENCH_PASSWORD\"}" "$BASE/api/v1/auth/login" \
  | sed -n 's/.*"accessToken":"\([^"]*\)".*/\1/p' || true)
[ -n "$TOKEN" ] || { echo "login failed (check BENCH_USER/BENCH_PASSWORD and the seed)"; exit 1; }
AUTH="Authorization: Bearer $TOKEN"
{
  echo "application.started.time (s): $(metric application.started.time)"
  echo "application.ready.time   (s): $(metric application.ready.time)"
  echo "heap used after startup (MB): $(to_mb "$(metric jvm.memory.used area:heap)")"
  echo "heap max (MB): $(to_mb "$(metric jvm.memory.max area:heap)")"
} | tee -a "$OUT/startup.txt"

# ---------- 2. Optional: upload benchmark photos ----------
if [ "$PHOTOS" -gt 0 ]; then
  require SUPABASE_URL SUPABASE_SERVICE_ROLE_KEY
  [ "${BENCH_SUPABASE_CONFIRM:-}" = benchmark-project ] \
    || die "BENCH_PHOTOS needs a benchmark-only Supabase project: set BENCH_SUPABASE_CONFIRM=benchmark-project"
  mkdir -p "$OUT/photos"
  cat > "$OUT/photos/GenJpeg.java" <<'JAVA'
import javax.imageio.IIOImage;
import javax.imageio.ImageIO;
import javax.imageio.ImageWriteParam;
import javax.imageio.ImageWriter;
import javax.imageio.stream.ImageOutputStream;
import java.awt.image.BufferedImage;
import java.io.File;
import java.util.Random;

/** Writes noisy gradient JPEGs (photo-like, ~2.5 MB at 2800x2100). Args: dir count width height */
public class GenJpeg {
    public static void main(String[] args) throws Exception {
        File dir = new File(args[0]);
        int count = Integer.parseInt(args[1]), w = Integer.parseInt(args[2]), h = Integer.parseInt(args[3]);
        ImageWriter writer = ImageIO.getImageWritersByFormatName("jpeg").next();
        ImageWriteParam param = writer.getDefaultWriteParam();
        param.setCompressionMode(ImageWriteParam.MODE_EXPLICIT);
        param.setCompressionQuality(0.92f);
        for (int i = 0; i < count; i++) {
            Random rnd = new Random(42L + i);
            BufferedImage img = new BufferedImage(w, h, BufferedImage.TYPE_INT_RGB);
            for (int y = 0; y < h; y++) {
                for (int x = 0; x < w; x++) {
                    int n = rnd.nextInt(48) - 24;
                    int r = clamp(x * 255 / w + n + i * 20), g = clamp(y * 255 / h + n), b = clamp((x + y) * 255 / (w + h) + n);
                    img.setRGB(x, y, (r << 16) | (g << 8) | b);
                }
            }
            try (ImageOutputStream os = ImageIO.createImageOutputStream(new File(dir, "photo-" + i + ".jpg"))) {
                writer.setOutput(os);
                writer.write(null, new IIOImage(img, null, null), param);
            }
        }
        writer.dispose();
    }

    private static int clamp(int v) { return Math.max(0, Math.min(255, v)); }
}
JAVA
  DISTINCT=$(( PHOTOS < 5 ? PHOTOS : 5 ))   # a few distinct files, reused round-robin
  java "$OUT/photos/GenJpeg.java" "$OUT/photos" "$DISTINCT" 2800 2100
  mapfile -t PRODUCT_IDS < <(curl -sf -H "$AUTH" "$BASE/api/v1/products" | grep -oE '"id":"[0-9a-f-]{36}"' | cut -d'"' -f4 | head -n "$PHOTOS")
  [ "${#PRODUCT_IDS[@]}" -gt 0 ] || die "no products found for the photo upload (seed first)"
  : > "$OUT/photos/upload.times"
  for i in "${!PRODUCT_IDS[@]}"; do
    f="$OUT/photos/photo-$(( i % DISTINCT )).jpg"
    curl -s -o /dev/null -w '%{http_code} %{time_total} %{size_upload}\n' -H "$AUTH" \
      -F "file=@$f;type=image/jpeg" "$BASE/api/v1/products/${PRODUCT_IDS[$i]}/image" >> "$OUT/photos/upload.times"
  done
  sort -k2 -g "$OUT/photos/upload.times" | awk '{n++; if ($1 !~ /^2/) bad++; t[n]=$2*1000; b+=$3}
    END{printf "photos uploaded: %d, non-2xx: %d, avg size: %.1f MB, p50: %.0f ms, max: %.0f ms\n", n, bad+0, b/n/1048576, t[int((n+1)/2)], t[n]}' \
    | tee "$OUT/photos.txt"
  rm -f "$OUT"/photos/*.jpg
fi

# ---------- 3. Endpoint series ----------
FROM=$(date -d "-11 months" +%Y-%m-01 2>/dev/null || date -v-11m +%Y-%m-01); TO=$(date +%Y-%m-%d)
ENDPOINTS=(
  "products|/api/v1/products"
  "sales|/api/v1/sales"
  "profit|/api/v1/profit"
  "stock_movements|/api/v1/stock-movements"
  "audit_logs|/api/v1/audit-logs"
  "expenses|/api/v1/expenses"
  "analytics_summary|/api/v1/analytics/summary?from=$FROM&to=$TO"
  "analytics_monthly|/api/v1/analytics/monthly?from=$FROM&to=$TO"
  "analytics_top|/api/v1/analytics/top-products?from=$FROM&to=$TO"
)
pgss_reset() { psql "$BENCH_PSQL_URL" -qAtc "select pg_stat_statements_reset()" >/dev/null 2>&1 || echo "WARN: pg_stat_statements unavailable" >&2; }
pgss_count() {
  psql "$BENCH_PSQL_URL" -qAtc "select coalesce(sum(calls),0) from pg_stat_statements
    where query not ilike '%pg_stat_statements%' and query <> ''
      and query !~* '^\\s*(set|show|begin|commit|rollback|start transaction)\\y'" 2>/dev/null || echo "n/a"
}

ROW_FMT="%-18s %7s %8s %8s %8s %10s %9s %9s %8s %6s\n"
# $1 name, $2 path, $3 timed runs, $4 warmup runs, $5 output table
bench_series() {
  local name=$1 path=$2 runs=$3 warmup=$4 table=$5 sqln hib supa l0 non2xx p50 p95 max bytes result
  for _ in $(seq "$warmup"); do curl -s -o /dev/null -H "$AUTH" "$BASE$path"; done
  # single isolated request: SQL statements (DB side), Hibernate statements, Supabase calls (log lines)
  sleep 1; pgss_reset; l0=$(wc -l < "$LOG")
  curl -s -o /dev/null -H "$AUTH" "$BASE$path"
  sleep 1; sqln=$(pgss_count)
  hib=$(tail -n +"$((l0 + 1))" "$LOG" | { grep -oE 'executing [0-9]+ JDBC statements' || true; } | awk '{s+=$2} END{print s+0}')
  supa=$(tail -n +"$((l0 + 1))" "$LOG" | grep -c 'Supabase Storage URI' || true)
  : > "$OUT/$name.times"
  for _ in $(seq "$runs"); do
    curl -s -o /dev/null -w '%{http_code} %{time_total} %{size_download}\n' -H "$AUTH" "$BASE$path" >> "$OUT/$name.times"
  done
  read -r non2xx p50 p95 max bytes < <(sort -k2 -g "$OUT/$name.times" | awk '
    {if ($1 !~ /^2/) bad++; t[NR]=$2*1000; b=$3}
    END{printf "%d %.0f %.0f %.0f %s\n", bad+0, t[int((NR+1)/2)], t[int(NR*0.95+0.999)], t[NR], b}')
  result=OK; if [ "$non2xx" -gt 0 ]; then result=FAIL; ANY_FAIL=1; fi
  # shellcheck disable=SC2059
  printf "$ROW_FMT" "$name" "$non2xx" "$p50" "$p95" "$max" "$bytes" "$sqln" "$hib" "$supa" "$result" | tee -a "$table"
}

# shellcheck disable=SC2059
printf "$ROW_FMT" endpoint non2xx p50_ms p95_ms max_ms bytes sql_stmts hib_stmts supabase result | tee "$OUT/endpoints.txt"
for e in "${ENDPOINTS[@]}"; do bench_series "${e%%|*}" "${e#*|}" "$RUNS" "$WARMUP" "$OUT/endpoints.txt"; done
{
  echo "heap used after endpoint runs (MB): $(to_mb "$(metric jvm.memory.used area:heap)")"
  echo "hikari active/pending now: $(metric hikaricp.connections.active) / $(metric hikaricp.connections.pending)"
  echo "process.cpu.usage now: $(metric process.cpu.usage)"
} | tee -a "$OUT/endpoints.txt"

# ---------- 4. PDF report (time, size, peak heap) ----------
echo
# shellcheck disable=SC2059
printf "$ROW_FMT" endpoint non2xx p50_ms p95_ms max_ms bytes sql_stmts hib_stmts supabase result | tee "$OUT/report.txt"
start_sampler jvm.memory.used area:heap "$OUT/report.heap"
bench_series report_pdf /api/v1/products/report/pdf "$PDF_RUNS" 1 "$OUT/report.txt"
stop_sampler
echo "peak heap during PDF runs (MB, sampled every 250 ms): $(to_mb "$(max_of "$OUT/report.heap")")" | tee -a "$OUT/report.txt"

# ---------- 5. Load test ----------
pick_load_tool() {
  if [ -n "${BENCH_LOAD_TOOL:-}" ]; then echo "$BENCH_LOAD_TOOL"
  elif command -v oha >/dev/null 2>&1; then echo oha
  elif command -v hey >/dev/null 2>&1; then echo hey
  else echo curl; fi
}

# Prints: requests non2xx_or_errors p50_ms p95_ms rps
load_oha() {
  local url=$1 out=$2
  oha -z "${LOAD_SECONDS}s" -c "$LOAD_CLIENTS" --no-tui --output-format json -H "$AUTH" "$url" > "$out" 2>/dev/null \
    || oha -z "${LOAD_SECONDS}s" -c "$LOAD_CLIENTS" --no-tui -j -H "$AUTH" "$url" > "$out" || true
  tr -d '\n ' < "$out" | awk '
    function num(key,   m) { if (match($0, "\"" key "\":[0-9.eE+-]+")) { m = substr($0, RSTART, RLENGTH); sub(/^[^:]*:/, "", m); return m + 0 } return 0 }
    function block(key,   m) { if (match($0, "\"" key "\":\\{[^}]*\\}")) return substr($0, RSTART, RLENGTH); return "" }
    {
      s = block("statusCodeDistribution"); total = 0; bad = 0
      while (match(s, /"[0-9][0-9][0-9]":[0-9]+/)) { kv = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
        code = substr(kv, 2, 3); split(kv, a, ":"); total += a[2]; if (code !~ /^2/) bad += a[2] }
      e = block("errorDistribution")
      while (match(e, /:[0-9]+/)) { v = substr(e, RSTART + 1, RLENGTH - 1); e = substr(e, RSTART + RLENGTH); bad += v; total += v }
      printf "%d %d %.0f %.0f %.1f\n", total, bad, num("p50") * 1000, num("p95") * 1000, num("requestsPerSec")
    }'
}

load_hey() {
  local url=$1 out=$2
  hey -z "${LOAD_SECONDS}s" -c "$LOAD_CLIENTS" -H "$AUTH" "$url" > "$out" || true
  awk '
    /^Error distribution:/ { inerr = 1; next }
    inerr { if ($1 ~ /^\[[0-9]+\]$/) { n = $1; gsub(/[^0-9]/, "", n); total += n; bad += n } next }
    /Requests\/sec:/ { rps = $2 }
    /^ *50% in/ { p50 = $3 * 1000 } /^ *95% in/ { p95 = $3 * 1000 }
    /^ *\[[0-9][0-9][0-9]\]/ { code = substr($1, 2, 3); total += $2; if (code !~ /^2/) bad += $2 }
    END { printf "%d %d %.0f %.0f %.1f\n", total, bad, p50, p95, rps }' "$out"
}

load_curl() {
  local url=$1 out=$2 end=$(( $(date +%s) + LOAD_SECONDS ))
  rm -f "$out".w*
  export url end AUTH out
  # shellcheck disable=SC2016
  seq "$LOAD_CLIENTS" | xargs -P "$LOAD_CLIENTS" -I{} bash -c '
    while [ "$(date +%s)" -lt "$end" ]; do
      curl -s -o /dev/null -w "%{http_code} %{time_total}\n" --max-time 60 -H "$AUTH" "$url" >> "$out.w{}" || true
    done' || true   # timeouts are recorded as code 000 and counted as errors below
  cat "$out".w* > "$out"; rm -f "$out".w*
  sort -k2 -g "$out" | awk -v secs="$LOAD_SECONDS" '
    { if ($1 !~ /^2/) bad++; t[NR] = $2 * 1000 }
    END { if (NR == 0) { print "0 0 0 0 0"; exit } printf "%d %d %.0f %.0f %.1f\n", NR, bad + 0, t[int((NR + 1) / 2)], t[int(NR * 0.95 + 0.999)], NR / secs }'
}

TOOL=$(pick_load_tool)
echo; echo "Load test: $LOAD_CLIENTS clients x ${LOAD_SECONDS}s per endpoint, tool: $TOOL" | tee "$OUT/load.txt"
LOAD_FMT="%-10s %9s %14s %8s %8s %8s %16s %6s\n"
# shellcheck disable=SC2059
printf "$LOAD_FMT" endpoint requests errors_non2xx p50_ms p95_ms rps hikari_pending_max result | tee -a "$OUT/load.txt"
for e in "products|/api/v1/products" "sales|/api/v1/sales"; do
  name=${e%%|*}; path=${e#*|}
  start_sampler hikaricp.connections.pending "" "$OUT/load-$name.pending"
  read -r total bad p50 p95 rps < <("load_$TOOL" "$BASE$path" "$OUT/load-$name.raw")
  stop_sampler
  pending=$(max_of "$OUT/load-$name.pending"); pending=${pending:-n/a}
  result=OK; if [ "$bad" -gt 0 ] || [ "$total" -eq 0 ]; then result=FAIL; ANY_FAIL=1; fi
  # shellcheck disable=SC2059
  printf "$LOAD_FMT" "$name" "$total" "$bad" "$p50" "$p95" "$rps" "$pending" "$result" | tee -a "$OUT/load.txt"
done

echo; echo "Done. Open $OUT/run.jfr in JDK Mission Control for CPU, allocation and heap detail; GC log: $OUT/gc.log"
if [ "$ANY_FAIL" -ne 0 ]; then
  echo "Some series returned non-2xx responses (rows marked FAIL); see $LOG." >&2
  exit 1
fi
