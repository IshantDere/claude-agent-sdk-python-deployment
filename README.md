# Claude Agent SDK Python Service

This project runs a Python Claude Agent SDK service behind LiteLLM and stores agent runs in Postgres.

## Services

- `agent`: FastAPI wrapper around `claude-agent-sdk`
- `litellm`: Anthropic-compatible LiteLLM proxy
- `postgres`: shared Postgres database for agent run data and LiteLLM metadata

## Start

```bash
cp .env.example .env
```

Edit `.env`:

- Set `LITELLM_VIRTUAL_KEY` and `LITELLM_MASTER_KEY` to real secret values.
- Set the provider key required by `LITELLM_MODEL`, for example `ANTHROPIC_API_KEY`.
- Change `LITELLM_UI_PASSWORD`.
- Keep `LITELLM_STORE_PROMPTS_IN_LOGS=True` only when you want LiteLLM UI request/response visibility.

Then run:

```bash
docker compose up --build
```

The agent API will be available at `http://localhost:3000`.
LiteLLM will be available at `http://localhost:4000`.

## Build And Push Images To Artifact Registry

The helper script builds both Docker images locally and pushes them to Google
Artifact Registry. It creates the Docker repository when it does not exist.

```bash
PROJECT_ID=your-gcp-project-id \
REGION=us-central1 \
REPOSITORY=claude-agent-images \
TAG=v1 \
./scripts/build-push-images.sh
```

`PROJECT_ID` defaults to the active `gcloud` project. `REGION`, `REPOSITORY`,
and `TAG` default to `us-central1`, `claude-agent-images`, and a UTC timestamp.
Use the two image URLs printed by the script as the Terraform `agent_image` and
`litellm_image` values.

## Create A LiteLLM Virtual Key

LiteLLM needs Postgres plus a master key to generate virtual keys. After the proxy is up, create a key from the LiteLLM UI or by calling LiteLLM's `/key/generate` endpoint with `LITELLM_MASTER_KEY`. Put the returned key in `.env` as `LITELLM_VIRTUAL_KEY`, then restart the agent.

## Run An Agent Task

```bash
curl -X POST http://localhost:3000/runs \
  -H 'Content-Type: application/json' \
  -d '{"prompt":"List files in the workspace using Bash or Glob."}'
```

Agent file operations happen in `./workspace`, mounted into the agent container as `/workspace`.

## API

- `GET /health`
- `POST /runs`
- `GET /runs/{run_id}`

The `POST /runs` body supports:

```json
{
  "prompt": "Find and fix the bug in auth.py",
  "session_id": "optional-existing-sdk-session",
  "cwd": "/workspace",
  "model": "anthropic/claude-sonnet-4-20250514",
  "max_turns": 10,
  "permission_mode": "acceptEdits",
  "tools": ["Read", "Write", "Edit", "Bash", "Glob", "Grep"],
  "allowed_tools": ["Read", "Write", "Edit", "Bash", "Glob", "Grep"]
}
```

## Notes

The Claude Agent SDK is configured with `ANTHROPIC_BASE_URL=http://litellm:4000` and receives only `LITELLM_VIRTUAL_KEY` as its Anthropic auth token/API key. Provider keys such as `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `GEMINI_API_KEY`, or `OPENROUTER_API_KEY` belong only on the LiteLLM service.
