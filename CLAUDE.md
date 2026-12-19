# StockCheck

## Git
- Никогда не коммить и не пушь в main. Каждая задача — ветка от актуального origin/main, пуш ветки и PR.
  docs/perf в git не добавлять.

## Сборка и прод
- Сборка: JDK 25, запущенный Docker Desktop, `./gradlew build` в папке backend/.
  Тесты с БД сами поднимают postgres:17 через Testcontainers (общий контейнер,
  `TestcontainersConfiguration` в тестах); внешний PostgreSQL и DB_URL не нужны.
  CI: .github/workflows/backend.yml (при изменениях в backend/**).
- Прод: Render (бесплатный тариф, засыпает при простое). Автодеплой не работает —
  деплой вручную после мёржа. Образ запускается с профилем prod: без надёжного
  JWT_SECRET (≥ 32 байт, не значение по умолчанию) приложение не стартует.
- База на проде: Supabase session pooler, регион ap-southeast-2. Пул Hikari на проде
  ограничен переменными Render: maximum-pool-size 4, minimum-idle 1. При изменении
  настроек Hikari в коде не поднимай эти значения выше: пулер Supabase держит мало
  соединений, при 10 прод не стартовал.

## Правила оптимизации производительности
- Отчёты: docs/perf/ — backend-audit.md, startup-report.md, postgres-audit.md,
  supabase-network-report.md; сводка находок — docs/perf/README.md.
  ID находок: C/H/M/L — backend-audit, PG-n, ST-n, NET-n — префиксы из docs/perf/README.md;
  номера разделов (3.1, 5.2…) — внутри отчётов.
- Бенчмарк: scripts/bench/ (запускается в WSL, не в Git Bash).
- Стек: Java 25, Spring Boot 4, Hibernate 7, PostgreSQL 17, Flyway (последняя миграция V15).
- Одна задача = одна ветка от актуального origin/main и отдельные коммиты. Не трогай то, что не относится к задаче.
- Контракт API (пути, поля JSON) не меняй, если задача прямо этого не требует.
  Клиенты: frontend/ (web) и mobile/ (Flutter).
- Никаких внешних HTTP-вызовов внутри @Transactional. Побочные эффекты в хранилище — только в afterCommit.
- Новые миграции только новыми файлами V16+, существующие не редактируй.
  CREATE INDEX CONCURRENTLY — в отдельной миграции без транзакции.
- После изменений ./gradlew build должен проходить. На каждое изменение поведения — тест
  (Testcontainers PostgreSQL; если тестов с БД ещё нет — настрой их).
- В конце дай краткий отчёт: что изменено, какие файлы, как проверено, какие есть риски.
