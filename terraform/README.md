# Google Cloud Terraform Deployment

This Terraform deploys two separate Cloud Run services and, by default, a minimal Cloud SQL Postgres database:

- `agent`
- `litellm`
- `claude-agent-postgres`

It does not create Artifact Registry or Secret Manager. Provide container image URLs and API keys through `terraform.tfvars`.

Before applying, the Cloud Run Admin API must already be enabled in your project. Terraform enables the Cloud SQL Admin API when `create_cloud_sql = true`. If your account does not have Service Usage Admin permissions, ask a project admin to run:

```bash
gcloud services enable run.googleapis.com --project PROJECT_ID
gcloud services enable sqladmin.googleapis.com --project PROJECT_ID
```

## Configure

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`.

By default, `database_url` and `litellm_database_url` are empty, and Terraform creates a small Cloud SQL instance for both services:

```hcl
create_cloud_sql      = true
cloud_sql_tier        = "db-f1-micro"
cloud_sql_disk_size_gb = 10
```

To use an external Postgres database instead, set `create_cloud_sql = false` and provide both database URLs.

## Build And Push Images

From the repo root, run the helper script. It creates the Artifact Registry
Docker repository if needed, configures Docker authentication, builds both
images locally, and pushes them:

```bash
PROJECT_ID=your-gcp-project-id \
REGION=us-central1 \
REPOSITORY=claude-agent-images \
TAG=v1 \
./scripts/build-push-images.sh
```

Put the two image URLs printed by the script in `terraform.tfvars`.

## Deploy

```bash
terraform init
terraform apply
```

## Test

```bash
curl -X POST "$(terraform output -raw agent_url)/runs" \
  -H "Content-Type: application/json" \
  -d '{"prompt":"Use the Write tool to create /workspace/hello.py with print(\"hello\")"}'
```

## Notes

- Cloud Run filesystems are ephemeral. Files written to `/workspace` will not persist across instance restarts.
- The default Terraform settings use low resources and scale-to-zero: `500m` CPU, `512Mi` memory, `min_instances = 0`, and `max_instances = 1` for each service.
- Cloud SQL does not scale to zero. The default database settings are intentionally small for development: shared-core `db-f1-micro`, zonal availability, 10 GB HDD, and backups disabled.
- `cloud_run_deletion_protection = false` is set for dev so Terraform can replace or destroy services. Set it to true for production and apply once before relying on it.
- Terraform variables marked `sensitive` are still stored in Terraform state. For production, use Secret Manager or a secure remote backend.
- `allow_unauthenticated_litellm` defaults to true because the agent calls LiteLLM by URL and authenticates with the LiteLLM virtual key.
