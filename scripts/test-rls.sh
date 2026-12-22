#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
container="$(docker run --rm -d -e POSTGRES_HOST_AUTH_METHOD=trust postgres:17-alpine)"
trap 'docker stop "$container" >/dev/null' EXIT
for attempt in {1..30}; do
  if docker exec "$container" pg_isready -h 127.0.0.1 -U postgres >/dev/null; then
    break
  fi
  sleep 1
done
run_sql() {
  docker exec -i "$container" psql -h 127.0.0.1 -U postgres -v ON_ERROR_STOP=1 < "$1"
}
run_sql test/database/bootstrap.sql
for migration in supabase/migrations/*.sql; do
  if [[ "$migration" == *_normalized_schema.sql ]]; then
    run_sql test/database/legacy_data.sql
  fi
  run_sql "$migration"
done
run_sql test/database/migration.sql
run_sql test/database/access.sql
run_sql test/database/users.sql
run_sql test/database/study_plan.sql
run_sql test/database/rename_book.sql
run_sql test/database/book_language.sql
run_sql test/database/practice.sql
run_sql test/database/trash.sql
