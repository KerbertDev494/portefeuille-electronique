#!/bin/sh
set -e

# Attend PostgreSQL
python - <<'PY'
import os, time, socket
host, port = os.environ.get("POSTGRES_HOST", "db"), int(os.environ.get("POSTGRES_PORT", "5432"))
for _ in range(60):
    try:
        socket.create_connection((host, port), 2).close(); break
    except OSError:
        time.sleep(1)
PY

# Premier lancement : génère les migrations si elles n'existent pas encore (à committer ensuite).
if [ "${AUTO_MAKEMIGRATIONS:-1}" = "1" ]; then python manage.py makemigrations --noinput; fi
python manage.py migrate --noinput
python manage.py collectstatic --noinput
if [ "${SEED_DEMO:-0}" = "1" ]; then python manage.py seed_demo; fi
exec "$@"
