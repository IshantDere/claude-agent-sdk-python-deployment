#!/usr/bin/env sh
set -eu

PROJECT_ID="${PROJECT_ID:-$(gcloud config get-value project 2>/dev/null)}"
REGION="${REGION:-us-central1}"
REPOSITORY="${REPOSITORY:-claude-agent-images}"
TAG="${TAG:-$(date -u +%Y%m%d-%H%M%S)}"

if [ -z "$PROJECT_ID" ] || [ "$PROJECT_ID" = "(unset)" ]; then
  echo "PROJECT_ID is required (or set a default gcloud project)." >&2
  exit 1
fi

for command_name in gcloud docker; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    echo "$command_name is required but was not found." >&2
    exit 1
  fi
done

registry="${REGION}-docker.pkg.dev"
image_prefix="${registry}/${PROJECT_ID}/${REPOSITORY}"
agent_image="${image_prefix}/agent:${TAG}"
litellm_image="${image_prefix}/litellm:${TAG}"

if ! gcloud artifacts repositories describe "$REPOSITORY" \
  --location "$REGION" \
  --project "$PROJECT_ID" >/dev/null 2>&1; then
  echo "Creating Artifact Registry repository: $REPOSITORY"
  gcloud artifacts repositories create "$REPOSITORY" \
    --repository-format docker \
    --location "$REGION" \
    --project "$PROJECT_ID"
fi

echo "Configuring Docker authentication for $registry"
gcloud auth configure-docker "$registry" --quiet

echo "Building $agent_image"
docker build --tag "$agent_image" .

echo "Building $litellm_image"
docker build --tag "$litellm_image" ./litellm

echo "Pushing $agent_image"
docker push "$agent_image"

echo "Pushing $litellm_image"
docker push "$litellm_image"

printf '\nImages pushed successfully:\nagent_image   = "%s"\nlitellm_image = "%s"\n' \
  "$agent_image" "$litellm_image"
