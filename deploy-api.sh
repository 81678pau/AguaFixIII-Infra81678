#!/bin/bash
set -euo pipefail
exec 9>/opt/aguafix/deploy.lock
flock -w 900 9
cd /opt/aguafix
# Esperar a que termine el primer arranque.
systemctl is-active --quiet aguafix.service
# pull y up son los comandos exigidos; migraciones se ejecutan en cada versión.
docker compose pull
# El contenedor de migraciones debe usar la imagen recién publicada.
docker compose up -d --wait postgres
docker compose run --rm --no-deps migrations
docker compose up -d --no-deps --force-recreate --wait api
# Nginx debe resolver de nuevo la IP del contenedor API recreado.
docker compose up -d --no-deps --force-recreate front
curl --fail --retry 12 --retry-delay 5 --retry-all-errors http://127.0.0.1/api/health
