# Dockerfile: the recipe for the course site's image.
# Each instruction adds a layer on top of the one before.

# Start from nginx's official image that runs as a normal user, not root
FROM nginxinc/nginx-unprivileged:stable-alpine

# A value given at build time (docker build --build-arg VERSION=...); "dev" if none is given
ARG VERSION=dev

# Put our web server settings and our pages into the image
COPY nginx/default.conf /etc/nginx/conf.d/default.conf
COPY site/ /usr/share/nginx/html/

# Briefly become root to write the version into every page, then go back to the normal user
USER root
RUN sed -i "s/__VERSION__/${VERSION}/g" /usr/share/nginx/html/*.html
USER nginx

# Documents the port nginx listens on inside the container
EXPOSE 8080

# Every 10 seconds Docker opens /health; 3 failures in a row = "unhealthy"
HEALTHCHECK --interval=10s --timeout=3s --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1:8080/health || exit 1
