#!/usr/bin/env bash
# StockCheck performance baseline runner (no source-code changes required).
#
# Runs on Linux or WSL. Requires: JDK 25, curl, psql, awk, the built jar, and a DEDICATED
# benchmark PostgreSQL 17 started with pg_stat_statements, for example:
#   docker run -d --name sc-bench -p 5435:5432 -e POSTGRES_DB=stockcheck -e POSTGRES_USER=stockcheck \
#     -e POSTGRES_PASSWORD=stockcheck postgres:17 -c shared_preload_libraries=pg_stat_statements
#
# Required environment (never commit real values):
#   BENCH_JAR           path to backend/build/libs/backend-0.0.1-SNAPSHOT.jar
#   BENCH_DB_URL        jdbc:postgresql://localhost:5435/stockcheck
#   BENCH_DB_USER, BENCH_DB_PASSWORD
#   BENCH_PSQL_URL      postgresql://stockcheck:...@localhost:5435/stockcheck  (same DB, for psql)
#   BENCH_USER          login to benchmark with (seed: u1_1 = owner of the large business)
#   BENCH_PASSWORD      that user's benchmark password
#   JWT_SECRET          any 64-hex-char value generated for the benchmark
# Optional:
#   BENCH_RUNS (default 30), BENCH_WARMUP (default 10), BENCH_PORT (default 8089)
#   SUPABASE_* variables of a benchmark-only Supabase project (leave unset for DB-only runs)
#   BENCH_JAVA_OPTS     extra JVM flags, e.g. "-XX:MaxRAMPercentage=75" to compare settings
set -euo pipefail

: "${BENCH_JAR:?}" "${BENCH_DB_URL:?}" "${BENCH_DB_USER:?}" "${BENCH_DB_PASSWORD:?}" \
  "${BENCH_PSQL_URL:?}" "${BENCH_USER:?}" "${BENCH_PASSWORD:?}" "${JWT_SECRET:?}"
RUNS=${BENCH_RUNS:-30}; WARMUP=${BENCH_WARMUP:-10}; PORT=${BENCH_PORT:-8089}
OUT=bench-$(date +%Y%m%d-%H%M%S); mkdir -p "$OUT"; LOG="$OUT/app.log"; BASE="http://localhost:$PORT"
echo "Results in $OUT"

# ---------- 0. Environment fingerprint ----------
{
  echo "date: $(date -Is)"; uname -a; java -version 2>&1 | head -1
  echo "cpus: $(nproc 2>/dev/null || echo ?)"; free -m 2>/dev/null | sed -n 2p || true
  psql "$BENCH_PSQL_URL" -Atc "select 'postgres: '||version()"
  psql "$BENCH_PSQL_URL" -Atc "select 'rows sales='||(select count(*) from sales)||' sale_items='||(select count(*) from sale_items)||' products='||(select count(*) from products)||' with_photo='||(select count(*) from products where image_path is not null)||' stock_movements='||(select count(*) from stock_movements)" 2>/dev/null || echo "rows: (schema not created yet)"
} | tee "$OUT/environment.txt"

# ---------- 1-4, 11-12. Startup ----------
export DB_URL="$BENCH_DB_URL" DB_USERNAME="$BENCH_DB_USER" DB_PASSWORD="$BENCH_DB_PASSWORD" PORT
T0=$(date +%s%3N)
java ${BENCH_JAVA_OPTS:-} \
  -Xlog:gc*:file="$OUT/gc.log":time,uptime \
  -XX:StartFlightRecording=filename="$OUT/startup.jfr",settings=profile,duration=600s \
  -jar "$BENCH_JAR" \
  --management.endpoints.web.exposure.include=health,metrics \
  --spring.jpa.properties.hibernate.generate_statistics=true \
  --logging.level.org.hibernate.engine.internal.StatisticalLoggingSessionEventListener=INFO \
  --logging.level.org.flywaydb=INFO \
  --logging.level.com.zaxxer.hikari=DEBUG \
  > "$LOG" 2>&1 &
PID=$!
trap 'kill $PID 2>/dev/null || true' EXIT
until curl -sf "$BASE/actuator/health" >/dev/null 2>&1; do
  kill -0 $PID 2>/dev/null || { echo "app exited, see $LOG"; exit 1; }; sleep 0.1
done
T1=$(date +%s%3N)
CPU_TICKS=$(awk '{print $14+$15}' /proc/$PID/stat 2>/dev/null || echo "")
HZ=$(getconf CLK_TCK 2>/dev/null || echo 100)
{
  echo "wall_ms_launch_to_health_up: $((T1-T0))"
  grep -o 'Started BackendApplication in [0-9.]* seconds (process running for [0-9.]*)' "$LOG" || true
  grep -o 'Root WebApplicationContext: initialization completed in [0-9]* ms' "$LOG" || true
  grep -E 'Successfully (validated|applied) [0-9]+ migration' "$LOG" || true
  grep -E 'HikariPool-1 - (Starting|Start completed|Added connection)' "$LOG" | head -3 || true
  [ -n "$CPU_TICKS" ] && echo "cpu_seconds_until_ready: $(awk -v t=$CPU_TICKS -v h=$HZ 'BEGIN{printf "%.2f", t/h}')"
} | tee "$OUT/startup.txt"

# ---------- auth ----------
TOKEN=$(curl -sf -H 'Content-Type: application/json' \
  -d "{\"username\":\"$BENCH_USER\",\"password\":\"$BENCH_PASSWORD\"}" "$BASE/api/v1/auth/login" \
  | sed -n 's/.*"accessToken":"\([^"]*\)".*/\1/p')
[ -n "$TOKEN" ] || { echo "login failed (check BENCH_USER/BENCH_PASSWORD and the seed)"; exit 1; }
AUTH="Authorization: Bearer $TOKEN"
metric() { curl -sf -H "$AUTH" "$BASE/actuator/metrics/$1${2:+?tag=$2}" | sed -n 's/.*"statistic":"VALUE","value":\([0-9.eE+-]*\).*/\1/p'; }
{
  echo "application.started.time (s): $(metric application.started.time)"
  echo "application.ready.time   (s): $(metric application.ready.time)"
  echo "heap used after startup (bytes): $(metric jvm.memory.used area:heap)"
  echo "heap max (bytes): $(metric jvm.memory.max area:heap)"
} | tee -a "$OUT/startup.txt"

# ---------- 5-10. Endpoints ----------
FROM=$(date -d "-11 months" +%Y-%m-01 2>/dev/null || date -v-11m +%Y-%m-01); TO=$(date +%Y-%m-%d)
ENDPOINTS=(
  "products|/api/v1/products"
  "sales|/api/v1/sales"
  "profit|/api/v1/profit"
  "analytics_summary|/api/v1/analytics/summary?from=$FROM&to=$TO"
)
pgss_reset() { psql "$BENCH_PSQL_URL" -qAtc "select pg_stat_statements_reset()" >/dev/null 2>&1 || echo "WARN: pg_stat_statements unavailable" >&2; }
pgss_count() { psql "$BENCH_PSQL_URL" -qAtc "select coalesce(sum(calls),0) from pg_stat_statements where query not ilike '%pg_stat_statements%' and query <> '' and query not ilike 'SET %' and query not ilike 'SHOW %'" 2>/dev/null || echo "n/a"; }

printf "%-18s %6s %9s %9s %9s %10s %8s %9s %8s\n" endpoint status p50_ms p95_ms max_ms bytes sql_stmts hib_stmts supabase | tee "$OUT/endpoints.txt"
for e in "${ENDPOINTS[@]}"; do
  name=${e%%|*}; path=${e#*|}
  for _ in $(seq "$WARMUP"); do curl -s -o /dev/null -H "$AUTH" "$BASE$path"; done
  # single isolated request: SQL statements (DB side), Hibernate statements, Supabase calls (log lines)
  sleep 1; pgss_reset; L0=$(wc -l < "$LOG")
  curl -s -o /dev/null -H "$AUTH" "$BASE$path"
  sleep 1; SQLN=$(pgss_count)
  HIB=$(tail -n +$((L0+1)) "$LOG" | grep -oE 'spent executing [0-9]+ JDBC statements' | awk '{s+=$3} END{print s+0}')
  SUPA=$(tail -n +$((L0+1)) "$LOG" | grep -c 'Supabase Storage URI' || true)
  # timed runs
  : > "$OUT/$name.times"
  for _ in $(seq "$RUNS"); do
    curl -s -o /dev/null -w '%{http_code} %{time_total} %{size_download}\n' -H "$AUTH" "$BASE$path" >> "$OUT/$name.times"
  done
  read -r code p50 p95 max bytes < <(sort -k2 -n "$OUT/$name.times" | awk '{c[NR]=$1;t[NR]=$2*1000;b=$3} END{printf "%s %.0f %.0f %.0f %s", c[1], t[int((NR+1)/2)], t[int(NR*0.95+0.999)], t[NR], b}')
  printf "%-18s %6s %9s %9s %9s %10s %8s %9s %8s\n" "$name" "$code" "$p50" "$p95" "$max" "$bytes" "$SQLN" "$HIB" "$SUPA" | tee -a "$OUT/endpoints.txt"
done
{
  echo "heap used after endpoint runs (bytes): $(metric jvm.memory.used area:heap)"
  echo "hikari active/pending now: $(metric hikaricp.connections.active) / $(metric hikaricp.connections.pending)"
  echo "process.cpu.usage now: $(metric process.cpu.usage)"
} | tee -a "$OUT/endpoints.txt"

echo; echo "Done. Open $OUT/startup.jfr in JDK Mission Control for CPU, allocation and heap detail; GC log: $OUT/gc.log"
