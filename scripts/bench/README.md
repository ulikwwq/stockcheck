# Бенчмарк бэкенда: Windows + WSL Ubuntu + Docker Desktop

Скрипт `stockcheck-bench.sh` запускает собранный jar против **отдельной** локальной базы
с синтетическими данными и меряет старт, эндпоинты, PDF-отчёт и нагрузку.
Запускать его нужно в WSL (Ubuntu), не в Git Bash.

Против продовой базы скрипт не запустится: если `BENCH_DB_URL` или `BENCH_PSQL_URL`
указывает на хост Supabase (`*.supabase.com`, `*.pooler.supabase.com`, `*.supabase.co`),
он завершится с ошибкой ещё до каких-либо действий.

## 0. Один раз: WSL и Docker

В PowerShell (от администратора), если Ubuntu в WSL ещё нет:

```powershell
wsl --install -d Ubuntu-24.04
```

В Docker Desktop: **Settings → Resources → WSL integration** → включить для Ubuntu-24.04.
После этого `docker` работает прямо из WSL. Проверка в терминале Ubuntu:

```bash
docker version
```

## 1. Один раз: что поставить в WSL

```bash
sudo apt update
sudo apt install -y curl gawk apache2-utils openssl ca-certificates gnupg

# psql 17 (в стандартном репозитории Ubuntu 24.04 только 16; берём репозиторий PostgreSQL)
sudo apt install -y postgresql-common
sudo /usr/share/postgresql-common/pgdg/apt.postgresql.org.sh -y
sudo apt install -y postgresql-client-17
psql --version            # psql (PostgreSQL) 17.x

# JDK 25 (Temurin): jar запускается внутри WSL, поэтому Java нужна и здесь
wget -qO- https://packages.adoptium.net/artifactory/api/gpg/key/public | sudo gpg --dearmor -o /usr/share/keyrings/adoptium.gpg
echo "deb [signed-by=/usr/share/keyrings/adoptium.gpg] https://packages.adoptium.net/artifactory/deb $(. /etc/os-release; echo $VERSION_CODENAME) main" \
  | sudo tee /etc/apt/sources.list.d/adoptium.list
sudo apt update && sudo apt install -y temurin-25-jdk
java -version             # openjdk version "25..."
```

По желанию, для нагрузочного прогона: [oha](https://github.com/hatoo/oha/releases)
(положить бинарник в `~/.local/bin`) или `sudo apt install hey`. Без них скрипт
использует `curl` в 20 параллельных процессах. Результат тот же, но сам `curl`
нагружает процессор сильнее.

## 2. Отдельная база для бенчмарка (порт 5435)

```bash
docker run -d --name sc-bench -p 5435:5432 \
  -e POSTGRES_DB=stockcheck -e POSTGRES_USER=stockcheck -e POSTGRES_PASSWORD=stockcheck \
  postgres:17 -c shared_preload_libraries=pg_stat_statements
```

Это не та база, что в `docker-compose.yml` (порт 5434), и не продовая. Начать с чистого листа:

```bash
docker rm -f sc-bench    # затем снова docker run ... выше
```

## 3. Сборка jar (в Windows)

В PowerShell или Git Bash в папке `backend`:

```bash
./gradlew bootJar
```

Jar появится в `backend\build\libs\backend-0.0.1-SNAPSHOT.jar`. Из WSL диск `C:` виден как `/mnt/c`:

```
/mnt/c/Users/<вы>/Documents/Programming/stockcheck/stockcheck/backend/build/libs/backend-0.0.1-SNAPSHOT.jar
```

## 4. Пароль, bcrypt-хэш и JWT_SECRET для бенчмарка

Пароль нужен только для бенчмарка. Не используйте настоящий.

```bash
BENCH_PASSWORD='bench-pass-123'
# bcrypt cost 10; htpasswd пишет префикс $2y$, приводим к $2a$ (Spring принимает оба)
BENCH_BCRYPT_HASH=$(htpasswd -bnBC 10 "" "$BENCH_PASSWORD" | tr -d ':\n' | sed 's/^\$2y\$/$2a$/')
JWT_SECRET=$(openssl rand -hex 32)
echo "$BENCH_BCRYPT_HASH"   # $2a$10$... (60 символов)
```

## 5. Переменные окружения

Удобно положить их в файл `~/bench.env`. Он только ваш, в git его не добавляйте:

```bash
cat > ~/bench.env <<EOF
export BENCH_JAR=/mnt/c/Users/<вы>/Documents/Programming/stockcheck/stockcheck/backend/build/libs/backend-0.0.1-SNAPSHOT.jar
export BENCH_DB_URL=jdbc:postgresql://localhost:5435/stockcheck
export BENCH_DB_USER=stockcheck
export BENCH_DB_PASSWORD=stockcheck
export BENCH_PSQL_URL=postgresql://stockcheck:stockcheck@localhost:5435/stockcheck
export BENCH_USER=u1_1
export BENCH_PASSWORD='$BENCH_PASSWORD'
export BENCH_BCRYPT_HASH='$BENCH_BCRYPT_HASH'
export JWT_SECRET=$JWT_SECRET
EOF
source ~/bench.env
```

`BENCH_DB_URL` — это JDBC-адрес для приложения, `BENCH_PSQL_URL` — та же база в формате
для `psql`. `u1_1` — владелец самого большого бизнеса в seed-данных: 2000 товаров, около 40 тыс. продаж.

## 6. Запуск: миграции → seed → замер

Удобнее всего работать из папки скрипта. Результаты складываются в текущую папку:

```bash
cd /mnt/c/Users/<вы>/Documents/Programming/stockcheck/stockcheck/scripts/bench
source ~/bench.env

# 6.1 Схема: создаёт pg_stat_statements, один раз запускает приложение (Flyway применяет миграции) и останавливает
BENCH_MODE=migrate ./stockcheck-bench.sh

# 6.2 Данные: около 200 бизнесов, 2000 товаров у первого, 13 месяцев продаж (займёт несколько минут)
BENCH_MODE=seed ./stockcheck-bench.sh

# 6.3 Время старта: 5 холодных запусков без профилирования, медиана
BENCH_MODE=startup ./stockcheck-bench.sh

# 6.4 Полный замер: старт с JFR, серии по эндпоинтам, PDF-отчёт, нагрузка 20 клиентов × 30 с
./stockcheck-bench.sh
```

Seed не идемпотентен: повторный запуск упадёт на уникальных логинах. Чтобы начать заново,
пересоздайте базу (раздел 2) и повторите 6.1–6.2.

Полезные настройки: `BENCH_RUNS` (по умолчанию 30), `BENCH_WARMUP` (10), `BENCH_PDF_RUNS` (5),
`BENCH_LOAD_SECONDS` (30), `BENCH_LOAD_CLIENTS` (20), `BENCH_LOAD_TOOL=oha|hey|curl`,
`BENCH_JAVA_OPTS="-XX:MaxRAMPercentage=75"` — чтобы сравнить разные настройки JVM.

### Фото (по желанию)

`BENCH_PHOTOS=N` загружает N сгенерированных JPEG по 2–3 МБ к первым N товарам. После этого
список товаров и PDF работают с настоящим Supabase Storage. Включайте это только с
**отдельным бенчмарк-проектом** Supabase, не с продовым:

```bash
export SUPABASE_URL=https://<bench-project>.supabase.co
export SUPABASE_SERVICE_ROLE_KEY=...
export SUPABASE_STORAGE_BUCKET=product-images
BENCH_SUPABASE_CONFIRM=benchmark-project BENCH_PHOTOS=100 ./stockcheck-bench.sh
```

Ссылки на фото остаются в базе (`image_path`), поэтому все следующие прогоны тоже будут с фото.

## 7. Где результаты

Каждый запуск создаёт папку `bench-<режим>-<дата-время>/` в текущей директории:

| Файл | Что внутри |
|---|---|
| `environment.txt` | версии ОС, Java, PostgreSQL, объём данных |
| `startup.txt` | время старта; в режиме startup — 5 запусков и медиана |
| `endpoints.txt` | по каждому эндпоинту: число не-2xx, p50/p95/max, размер ответа, SQL-запросы (pg_stat_statements), JDBC-запросы Hibernate, вызовы Supabase, OK/FAIL |
| `report.txt` | PDF-отчёт: время, размер, пик heap |
| `load.txt` | нагрузка на /products и /sales: запросы, ошибки, p50/p95, RPS, пик `hikaricp.connections.pending` |
| `photos.txt` | итоги загрузки фото (если включена) |
| `run.jfr`, `gc.log`, `app.log` | профиль для JDK Mission Control, лог GC, лог приложения |

Строка с хотя бы одним не-2xx ответом помечается `FAIL`, и тогда скрипт завершается
с кодом 1. Причину ищите в `app.log`. В нагрузочном тесте запрос, не уложившийся в 60 с,
записывается как код `000` и тоже считается ошибкой.

Если приложение не остановилось за 60 с после SIGTERM (например, после OutOfMemoryError),
скрипт добивает его через SIGKILL и пишет об этом; `run.jfr` в этом случае может быть неполным.

Пик heap и пик `pending` — это максимум значений, которые скрипт снимает каждые 250 мс, а не точный максимум.
