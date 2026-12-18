#!/usr/bin/env bash
set -u
URL="${1:-http://127.0.0.1:4499/}"
TIMEOUT="${TIMEOUT:-10}"
LOG_FILE="${LOG_FILE:-./app-health.log}"
timestamp=$(date '+%F %T')

if ! command -v curl >/dev/null 2>&1; then
  echo "ERROR: curl is required" >&2
  exit 2
fi

status=$(curl -L -sS -o /dev/null -w '%{http_code}' --max-time "$TIMEOUT" "$URL" 2>/dev/null) || status="000"
if [[ "$status" =~ ^2[0-9][0-9]$ ]]; then
  echo "[$timestamp] UP - $URL returned HTTP $status" | tee -a "$LOG_FILE"
  exit 0
else
  echo "[$timestamp] DOWN - $URL returned HTTP ${status:-000}" | tee -a "$LOG_FILE"
  exit 1
fi
