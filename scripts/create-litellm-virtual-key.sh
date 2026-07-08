#!/usr/bin/env sh
set -eu

LITELLM_URL="${LITELLM_URL:-http://localhost:4000}"
MODEL="${LITELLM_MODEL:-anthropic/claude-sonnet-4-20250514}"

if [ -z "${LITELLM_MASTER_KEY:-}" ]; then
  echo "LITELLM_MASTER_KEY is required" >&2
  exit 1
fi

curl -sS "${LITELLM_URL}/key/generate" \
  --header "Authorization: Bearer ${LITELLM_MASTER_KEY}" \
  --header "Content-Type: application/json" \
  --data-raw "{\"models\":[\"${MODEL}\"],\"metadata\":{\"service\":\"claude-agent-sdk-python\"}}"
