ARG PYTHON_VERSION=3.14
ARG BASE_TAG=${PYTHON_VERSION}-slim

FROM python:${BASE_TAG}
ARG PYTHON_VERSION

# No se sobrescribe PYTHON_VERSION (la define la imagen oficial): se usa LIN_PYTHON_VERSION.
ENV WORKSPACE=workspace \
    PORT=8000 \
    LIN_PYTHON_VERSION=${PYTHON_VERSION} \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_NO_CACHE_DIR=1

# Usuario no root con el mismo UID/GID que la imagen dotnet.
# setpriv (util-linux) viene en las imagenes slim basadas en Debian.
RUN groupadd --system --gid 64198 app \
    && useradd --system --uid 64198 --gid app --home-dir /home/app --create-home --shell /usr/sbin/nologin app

WORKDIR /

COPY run-app.sh /usr/local/bin/run-app
# Aplicacion por defecto: se usa cuando el volumen no trae una aplicacion desplegada.
COPY src/SampleApp/ /opt/default/

RUN sed -i 's/\r$//' /usr/local/bin/run-app \
    && chmod +x /usr/local/bin/run-app \
    && mkdir -p /workspace/release /workspace/artifact \
    && chown -R app:app /workspace

# Se arranca como root solo para preparar el volumen; run-app baja a "app" con setpriv.

EXPOSE 8000

ENTRYPOINT ["/usr/local/bin/run-app"]
