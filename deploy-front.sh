#!/bin/bash
set -euo pipefail
exec 9>/opt/aguafix/deploy.lock
flock -w 900 9
cd /opt/aguafix
systemctl is-active --quiet aguafix.service
docker compose pull front
docker compose up -d --no-deps --force-recreate front
curl --fail --retry 12 --retry-delay 5 --retry-all-errors http://127.0.0.1/app/
