#!/bin/sh
set -e

workspace="${WORKSPACE:-workspace}"
DEFAULT_DIR="/opt/default"

# D12: se sirve "artifact"; si no existe o esta vacia, fallback a "release" (contenedores previos).
APP_DIR="/${workspace}/artifact"
if [ ! -d "$APP_DIR" ] || [ -z "$(ls -A "$APP_DIR" 2>/dev/null)" ]; then APP_DIR="/${workspace}/release"; fi

# El entrypoint arranca como root para poder preparar el volumen (que suele
# montarse con dueño root) y despues baja a "app" para ejecutar la aplicacion.
# D7: reescribe los shebangs de .packages/bin (generados en el runner del CI) al Python de la imagen.
# Es idempotente; se ejecuta como root (los archivos del artefacto pueden ser de root) y otra vez como "app".
rewrite_shebangs() {
  if [ -d "$1/.packages/bin" ]; then
    for f in "$1"/.packages/bin/*; do
      if [ -f "$f" ] && head -n 1 "$f" | grep -q '^#!.*python'; then
        sed -i '1s|^#!.*$|#!/usr/local/bin/python|' "$f" 2>/dev/null || true
      fi
    done
  fi
}

if [ "$(id -u)" = "0" ]; then
  mkdir -p "$APP_DIR"
  chown app:app "/${workspace}" "$APP_DIR" 2>/dev/null || true
  rewrite_shebangs "$APP_DIR"
  exec setpriv --reuid=app --regid=app --init-groups "$0" "$@"
fi

export HOME="${HOME:-/home/app}"
export PORT="${PORT:-8000}"

cd "$APP_DIR"

ENV_FILE="/${workspace}/envs/.env"
if [ -f "$ENV_FILE" ]; then
  echo "Cargando variables de entorno desde $ENV_FILE"
  set -a
  . "$ENV_FILE"
  set +a
else
  echo "No se encontro archivo de entorno en $ENV_FILE, continuando..."
fi

# Comando de inicio opcional (si esta vacio se busca main.py, app.py, server.py o wsgi.py).
START_COMMAND="${START_COMMAND:-}"

PKG_DIR="$APP_DIR/.packages"
if [ ! -d "$PKG_DIR" ] && [ -f "$APP_DIR/requirements.txt" ]; then
    echo "[run-app] .packages no existe: instalando requirements.txt" >&2
    pip install --target "$PKG_DIR" -r "$APP_DIR/requirements.txt" || echo "[run-app] pip install falló; se continúa sin dependencias" >&2
fi
if [ -d "$PKG_DIR" ]; then
    export PYTHONPATH="$PKG_DIR${PYTHONPATH:+:$PYTHONPATH}"
    if [ -d "$PKG_DIR/bin" ]; then
        rewrite_shebangs "$APP_DIR"
        export PATH="$PKG_DIR/bin:$PATH"
    fi
fi
if [ -n "$START_COMMAND" ]; then
    echo "[run-app] START_COMMAND: $START_COMMAND" >&2
    exec sh -c "$START_COMMAND"
fi
for entry in main.py app.py server.py wsgi.py; do
    if [ -f "$APP_DIR/$entry" ]; then
        echo "[run-app] entrypoint: $entry" >&2
        exec python "$APP_DIR/$entry"
    fi
done
echo "[run-app] sin app: sirviendo la app de ejemplo" >&2
cd "$DEFAULT_DIR"
exec python "$DEFAULT_DIR/main.py"
