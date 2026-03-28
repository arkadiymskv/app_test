#!/usr/bin/env bash
# Применить миграции к облачному Supabase.
# Нужен один из вариантов в .env:
#   • DATABASE_URL (или SUPABASE_DATABASE_URL) — supabase db push --db-url
#   • SUPABASE_ACCESS_TOKEN — link + db push
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [ -f "$ROOT/.env" ]; then
  set -a
  # shellcheck source=/dev/null
  . "$ROOT/.env"
  set +a
fi

PROJECT_REF="${SUPABASE_PROJECT_REF:-oaesrcdoswaevwbjoptu}"
DB_URL="${DATABASE_URL:-${SUPABASE_DATABASE_URL:-}}"

run_supabase() {
  if [ -x "$ROOT/node_modules/.bin/supabase" ]; then
    "$ROOT/node_modules/.bin/supabase" "$@"
  elif command -v supabase >/dev/null 2>&1; then
    supabase "$@"
  elif command -v npx >/dev/null 2>&1; then
    npx supabase "$@"
  else
    echo "Нужен Supabase CLI: npm install в каталоге проекта."
    exit 1
  fi
}

if [ -n "$DB_URL" ]; then
  echo "Применение миграций через DATABASE_URL…"
  run_supabase db push --yes --db-url "$DB_URL"
  echo "Готово (проект с ref $PROJECT_REF)."
  exit 0
fi

if [ -z "${SUPABASE_ACCESS_TOKEN:-}" ]; then
  echo "Укажите в .env один из вариантов:"
  echo "  • DATABASE_URL — строка URI из Dashboard → Settings → Database"
  echo "  • SUPABASE_ACCESS_TOKEN — Dashboard → Account → Access Tokens"
  exit 1
fi

LINK_ARGS=(link --project-ref "$PROJECT_REF" --yes)
PUSH_ARGS=(db push --yes)
if [ -n "${SUPABASE_DB_PASSWORD:-}" ]; then
  LINK_ARGS+=(-p "$SUPABASE_DB_PASSWORD")
  PUSH_ARGS+=(-p "$SUPABASE_DB_PASSWORD")
fi

run_supabase "${LINK_ARGS[@]}"
run_supabase "${PUSH_ARGS[@]}"

echo "Миграции применены к проекту $PROJECT_REF."
