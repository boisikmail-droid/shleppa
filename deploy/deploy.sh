#!/usr/bin/env bash
set -euo pipefail

cd "${APP_DIR:-$(dirname -- "${BASH_SOURCE[0]}")/..}"

compose=(docker compose --project-name hat -f docker/docker-compose.prod.yml)
if [[ -f docker/.env ]]; then
  compose+=(--env-file docker/.env)
fi

"${compose[@]}" up --build -d --wait --wait-timeout 180

published=$("${compose[@]}" port web 80)
port=${published##*:}
app_url="http://127.0.0.1:$port"

for ((attempt=1; attempt<=45; attempt++)); do
  if curl --fail --silent --max-time 5 "$app_url/" >/dev/null &&
    response=$(curl --silent --max-time 5 "$app_url/api/session/0/state") &&
    [[ "$response" == '{"error":"Session not found"}' ]]; then
    echo "Frontend and API ready at $app_url"
    exit 0
  fi
  sleep 2
done

"${compose[@]}" logs --tail 60 php web
echo 'Frontend or API failed the readiness check' >&2
exit 1
