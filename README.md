# Python – imagen Docker

Imagen basada en `python:<versión>-slim` (Debian/glibc) que ejecuta una aplicación web Python HTTP desde un volumen montado en `/workspace`. Si el volumen no trae ninguna aplicación, sirve una app de ejemplo.

Imagen publicada: `linplatform/python`

## Tags

| Tag | Python |
|-----|--------|
| `latest`, `3.14` | 3.14 |
| `3.12` | 3.12 |
| `3.13` | 3.13 |
| `3.15` | 3.15 |

Arquitecturas: `linux/amd64` y `linux/arm64`.

## Uso rápido

```bash
docker run -d -p 8000:8000 -v $(pwd)/workspace:/workspace linplatform/python:3.14
```

Sin aplicación en `/workspace/artifact`, se muestra la app de ejemplo en `http://localhost:8000` (`/` y `/health` devuelven `{"status":"ok","python":"3.14"}`).

## Estructura del volumen

```
/workspace
├── artifact/     # aplicación a ejecutar (si no existe o está vacía, se usa `release/` como respaldo)
│   ├── requirements.txt
│   └── .packages/   # dependencias instaladas con `pip install --target .packages` (opcional)
└── envs/.env     # variables de entorno (opcional)
```

## Comportamiento de arranque (`run-app.sh`)

1. Arranca como `root` para preparar el volumen y luego baja al usuario `app` (UID/GID 64198) con `setpriv`.
2. Carga `/workspace/envs/.env` si existe.
3. Dependencias (D6):
   - si existe `.packages`, se añade a `PYTHONPATH` y `.packages/bin` a `PATH`;
   - si no existe `.packages` pero sí `requirements.txt`, ejecuta `pip install --target .packages -r requirements.txt` al arrancar (si falla, lo registra en stderr y continúa).
4. Shebang (D7): los scripts de `.packages/bin` (uvicorn, gunicorn...) traen la ruta del Python del runner de CI. Antes de arrancar, se reescribe su primera línea a `#!/usr/local/bin/python` (idempotente).
5. Comando de inicio (D5): si `START_COMMAND` está definido, se ejecuta con `sh -c` (puede usar `$PORT`). Si no, se busca `main.py`, `app.py`, `server.py`, `wsgi.py` en ese orden y se ejecuta `python <archivo>`.
6. Si no hay aplicación, ejecuta la app de ejemplo de `/opt/default`.

## Variables de entorno

| Variable | Por defecto | Descripción |
|----------|-------------|-------------|
| `PORT` | `8000` | Puerto de escucha (la app debe escuchar en `0.0.0.0`) |
| `WORKSPACE` | `workspace` | Nombre del directorio de trabajo en `/` |
| `START_COMMAND` | – | Comando de inicio personalizado |
| `LIN_PYTHON_VERSION` | según tag | Versión de Python de la imagen (`PYTHON_VERSION` la define la imagen oficial) |

## Ejemplos de `START_COMMAND`

```bash
# FastAPI
uvicorn main:app --host 0.0.0.0 --port $PORT
# Flask (con gunicorn)
gunicorn --bind 0.0.0.0:$PORT app:app
# Django (con gunicorn)
gunicorn --bind 0.0.0.0:$PORT miproyecto.wsgi:application
# Alternativa sin depender del shebang
python -m uvicorn main:app --host 0.0.0.0 --port $PORT
```

## Construcción local

```bash
docker build --build-arg PYTHON_VERSION=3.14 --build-arg BASE_TAG=3.14-slim -t linplatform/python:3.14 .
```

`BASE_TAG` es opcional (por defecto `<PYTHON_VERSION>-slim`). O con el script interactivo (PowerShell), que permite elegir versión (3.12, 3.13, 3.14, 3.15) y subir a Docker Hub:

```powershell
./publish.ps1
```

## CI/CD

El workflow `.github/workflows/publish.yml` construye las cuatro versiones para `amd64` y `arm64`:

- **Pull requests:** solo construye.
- **Push a `main`, ejecución manual y cron semanal (lunes 05:00 UTC):** construye y publica en Docker Hub.

Secrets requeridos: `DOCKERHUB_USERNAME` y `DOCKERHUB_TOKEN`.

## Estructura del repositorio

```
.
├── Dockerfile
├── run-app.sh              # entrypoint
├── publish.ps1             # build/push manual
├── src/SampleApp/          # aplicación por defecto
└── .github/workflows/      # publicación automática
```
