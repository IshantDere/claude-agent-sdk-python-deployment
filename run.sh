#!/usr/bin/env sh
set -eu

curl -sS -X POST "http://localhost:${AGENT_PORT:-3000}/runs" \
  -H "Content-Type: application/json" \
  -d '{"prompt":"Use the Write tool to create a new file named test.py with a short hello world Python script.","tools":["Read","Write","Edit","Bash","Glob","Grep"],"allowed_tools":["Read","Write","Edit","Bash","Glob","Grep"]}'
