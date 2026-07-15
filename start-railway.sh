#!/usr/bin/env bash
set -euo pipefail

export HOST="0.0.0.0"
export PORT="${PORT:-8000}"

echo "==> [railway] PasarGuard starting on ${HOST}:${PORT}"
cd /code

echo "==> [railway] Running database migrations..."
python -m alembic upgrade head 2>/dev/null || {
    echo "!! alembic failed, trying create_all..."
    python -c "
from app.db.base import Base, engine
Base.metadata.create_all(bind=engine)
print('DB created OK')
" || echo "!! DB init failed, continuing anyway..."
}

if [ -n "${SUDO_USERNAME:-}" ] && [ -n "${SUDO_PASSWORD:-}" ]; then
    echo "==> [railway] Creating sudo admin '${SUDO_USERNAME}'..."
    python pasarguard-cli.py admins create \
        --username "${SUDO_USERNAME}" \
        --password "${SUDO_PASSWORD}" \
        --sudo 2>/dev/null \
    || echo "!! Admin already exists or creation failed, continuing..."
fi

echo "==> [railway] Launching PasarGuard..."
exec python main.py --host "${HOST}" --port "${PORT}"
