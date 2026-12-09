#!/usr/bin/env bash
# One-command operational health check across Data4T disk, Docker core containers,
# macOS launchd host daemons, and key HTTP/TCP service ports.
set -euo pipefail

echo "=== 1. Data4T External Volume ==="
if [ -d /Volumes/Data4T/docker-volumes ]; then
  df -h /Volumes/Data4T | awk 'NR==1 || NR==2'
else
  echo "ERROR: /Volumes/Data4T/docker-volumes not mounted!"
fi

echo ""
echo "=== 2. Docker Core Containers ==="
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | grep -E "NAMES|mongo6|qdrant|quant_keycloak|quant_api|quant_ui|airflow-postgres" || true

echo ""
echo "=== 3. Host launchd Daemons ==="
launchctl list | grep -E "com\.quant\.|com\.xiangyu\.jobagent" || echo "(no matching launchd labels)"

echo ""
echo "=== 4. Local Service Endpoints ==="
for item in \
  "quant_ui|http://127.0.0.1:18080/" \
  "quant_api|http://127.0.0.1:18081/api/health" \
  "quant_ai|http://127.0.0.1:18000/api/markets/pipeline/health" \
  "qdrant|http://127.0.0.1:26333/readyz" \
  "keycloak|http://127.0.0.1:18082/realms/quant/.well-known/openid-configuration" \
  "job_agent|http://127.0.0.1:5050/"; do
  name="${item%%|*}"
  url="${item#*|}"
  code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 2 "$url" || echo "000")
  printf "  %-12s -> HTTP %s (%s)\n" "$name" "$code" "$url"
done
