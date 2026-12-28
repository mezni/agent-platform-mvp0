#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd -- "${SCRIPT_DIR}/../.." && pwd)"

cd "${ROOT_DIR}"

echo "Validating client environment configuration..."
uv run pytest tests/client_environment -v

echo
echo "Validating Docker Compose configuration..."

if [[ ! -f .env ]]; then
    echo "ERROR: .env is missing. Run scripts/client-env/up.sh first."
    exit 1
fi

docker compose \
    --env-file .env \
    -f infrastructure/docker/docker-compose.client.yml \
    config --quiet

echo "Configuration validation passed."
