#!/usr/bin/env sh
set -eu

if [ -f .env ]; then
  set -a
  . ./.env
  set +a
fi

curl -sS -X POST "${AGENT_URL%/}/runs" \
  -H "Content-Type: application/json" \
  -d '{
    "prompt": "Use the Write tool to create /workspace/main.py containing a working FastAPI application. Do not only describe the code. Write the file, then use the Read tool to verify it.",
    "tools": ["Read", "Write", "Edit", "Bash", "Glob", "Grep"],
    "allowed_tools": ["Read", "Write", "Edit", "Bash", "Glob", "Grep"],
    "permission_mode": "acceptEdits",
    "max_turns": 10
  }'