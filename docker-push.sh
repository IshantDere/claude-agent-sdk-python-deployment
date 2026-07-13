#!/usr/bin/env bash
set -euo pipefail

# Usage:
#   PROJECT_ID=my-gcp-project \
#   REGION=us-central1 \
#   REPOSITORY=claude-agent-images \
#   TAG=v1 \
#   bash docker-push.sh

PROJECT_ID="${PROJECT_ID:-$(gcloud config get-value project 2>/dev/null)}"
REGION="${REGION:-us-central1}"
REPOSITORY="${REPOSITORY:-claude-agent-images}"
TAG="${TAG:-$(date -u +%Y%m%d-%H%M%S)}"

if [[ -z "${PROJECT_ID}" || "${PROJECT_ID}" == "(unset)" ]]; then
  echo "Error: set PROJECT_ID or configure a default gcloud project." >&2
  exit 1
fi

for command_name in gcloud docker; do
  if ! command -v "${command_name}" >/dev/null 2>&1; then
    echo "Error: ${command_name} is required but was not found." >&2
    exit 1
  fi
done

REGISTRY="${REGION}-docker.pkg.dev"
IMAGE_PREFIX="${REGISTRY}/${PROJECT_ID}/${REPOSITORY}"
LITELLM_IMAGE="${IMAGE_PREFIX}/litellm:${TAG}"
AGENT_IMAGE="${IMAGE_PREFIX}/agent:${TAG}"

# Create the Docker repository when it does not already exist.
if ! gcloud artifacts repositories describe "${REPOSITORY}" \
  --location "${REGION}" \
  --project "${PROJECT_ID}" >/dev/null 2>&1; then
  echo "Creating Artifact Registry repository: ${REPOSITORY}"
  gcloud artifacts repositories create "${REPOSITORY}" \
    --repository-format=docker \
    --location="${REGION}" \
    --project="${PROJECT_ID}"
fi

echo "Configuring Docker authentication for ${REGISTRY}"
gcloud auth configure-docker "${REGISTRY}" --quiet

echo "Building LiteLLM image: ${LITELLM_IMAGE}"
docker build --file litellm/Dockerfile --tag "${LITELLM_IMAGE}" litellm

echo "Building agent image: ${AGENT_IMAGE}"
docker build --file Dockerfile --tag "${AGENT_IMAGE}" .

echo "Pushing LiteLLM image: ${LITELLM_IMAGE}"
docker push "${LITELLM_IMAGE}"

echo "Pushing agent image: ${AGENT_IMAGE}"
docker push "${AGENT_IMAGE}"

printf '\nImages pushed successfully:\nLiteLLM: %s\nAgent:   %s\n' \
  "${LITELLM_IMAGE}" "${AGENT_IMAGE}"
