
#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(git rev-parse --show-toplevel)"
CLIENT_DIR="$ROOT_DIR/environments/clients/insurance-demo"
SECURITY_DIR="$CLIENT_DIR/databases/bi/security"

ENV_FILE="$ROOT_DIR/.env"
CONTAINER="insurance-demo-postgres"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "ERROR: Root .env file not found" >&2
  exit 1
fi

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

: "${POSTGRES_USER:?POSTGRES_USER is required}"
: "${POSTGRES_DB:?POSTGRES_DB is required}"
: "${BI_DB_PASSWORD:?BI_DB_PASSWORD is required}"

if ! docker inspect "$CONTAINER" >/dev/null 2>&1; then
  echo "ERROR: PostgreSQL container does not exist" >&2
  exit 1
fi

if [[ "$(docker inspect -f '{{.State.Running}}' "$CONTAINER")" != "true" ]]; then
  echo "ERROR: PostgreSQL container is not running" >&2
  exit 1
fi

echo "Applying BI reader role configuration..."

docker exec -i "$CONTAINER" \
  psql -v ON_ERROR_STOP=1 \
  -U "$POSTGRES_USER" \
  -d "$POSTGRES_DB" \
  < "$SECURITY_DIR/roles.sql"

echo "Setting BI reader password..."

docker exec -i "$CONTAINER" \
  psql -v ON_ERROR_STOP=1 \
  -v "bi_password=$BI_DB_PASSWORD" \
  -U "$POSTGRES_USER" \
  -d "$POSTGRES_DB" \
  -f "$SECURITY_DIR/set-reader-password.sql"

echo "Verifying database permissions..."

docker exec -i "$CONTAINER" \
  psql -v ON_ERROR_STOP=1 \
  -U "$POSTGRES_USER" \
  -d "$POSTGRES_DB" \
  < "$SECURITY_DIR/verify-permissions.sql"

echo "BI reader security configuration applied successfully."

