# Página web de Neo Strings servida con nginx.
# Solo copia la carpeta build/web (página, capturas, tráiler y descargas).
FROM nginx:1.27-alpine

# Configuración propia: tipos de archivo, caché, descargas y cabeceras.
COPY docker/nginx.conf /etc/nginx/conf.d/default.conf

# Contenido del sitio.
COPY build/web/ /usr/share/nginx/html/

# El archivo de instrucciones de despliegue no se publica.
RUN rm -f /usr/share/nginx/html/DESPLEGAR.md

EXPOSE 80

# Coolify (y Docker) usan esto para saber si el contenedor está sano.
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
  CMD wget -q --spider http://127.0.0.1/healthz || exit 1
