variable "project_id" {
  description = "Google Cloud project ID."
  type        = string
}

variable "region" {
  description = "Google Cloud region for both Cloud Run services."
  type        = string
  default     = "us-central1"
}

variable "agent_service_name" {
  type    = string
  default = "claude-agent"
}

variable "litellm_service_name" {
  type    = string
  default = "litellm"
}

variable "cloud_run_deletion_protection" {
  description = "Protect Cloud Run services from Terraform destroy. Keep false for dev when services may be replaced."
  type        = bool
  default     = false
}

variable "agent_image" {
  description = "Fully-qualified agent container image URL."
  type        = string
}

variable "litellm_image" {
  description = "Fully-qualified LiteLLM container image URL."
  type        = string
}

variable "database_url" {
  description = "Optional external Postgres URL used by the agent service. Leave empty to use the Terraform-created Cloud SQL database."
  type        = string
  sensitive   = true
  default     = ""
}

variable "litellm_database_url" {
  description = "Optional external Postgres URL used by LiteLLM. Leave empty to use the Terraform-created Cloud SQL database."
  type        = string
  sensitive   = true
  default     = ""
}

variable "create_cloud_sql" {
  description = "Create a minimal Cloud SQL Postgres instance and use it for both services when database URLs are empty."
  type        = bool
  default     = true
}

variable "cloud_sql_instance_name" {
  description = "Cloud SQL instance name."
  type        = string
  default     = "claude-agent-postgres"
}

variable "cloud_sql_database_name" {
  description = "Postgres database name for the agent and LiteLLM."
  type        = string
  default     = "agentdb"
}

variable "cloud_sql_database_user" {
  description = "Postgres database user for the agent and LiteLLM."
  type        = string
  default     = "agent"
}

variable "cloud_sql_database_version" {
  description = "Cloud SQL Postgres version."
  type        = string
  default     = "POSTGRES_16"
}

variable "cloud_sql_tier" {
  description = "Cloud SQL machine tier. db-f1-micro is the smallest low-cost shared-core tier."
  type        = string
  default     = "db-f1-micro"
}

variable "cloud_sql_disk_size_gb" {
  description = "Cloud SQL disk size in GB. Cloud SQL requires at least 10 GB."
  type        = number
  default     = 10
}

variable "cloud_sql_deletion_protection" {
  description = "Protect the Cloud SQL instance from accidental Terraform deletion."
  type        = bool
  default     = false
}

variable "anthropic_base_url" {
  description = "Optional LiteLLM URL for the agent. Leave empty to use the Terraform-created LiteLLM Cloud Run URL."
  type        = string
  default     = ""
}

variable "agent_permission_mode" {
  type    = string
  default = "acceptEdits"
}

variable "agent_max_turns" {
  type    = number
  default = 10
}

variable "agent_tools" {
  type    = string
  default = "Read,Write,Edit,Bash,Glob,Grep,WebSearch,WebFetch"
}

variable "agent_allowed_tools" {
  type    = string
  default = "Read,Write,Edit,Bash,Glob,Grep,WebSearch,WebFetch"
}

variable "agent_workdir" {
  type    = string
  default = "/workspace"
}

variable "litellm_model" {
  type    = string
  default = "anthropic/claude-sonnet-4-20250514"
}

variable "litellm_master_key" {
  description = "LiteLLM master key."
  type        = string
  sensitive   = true
}

variable "litellm_virtual_key" {
  description = "LiteLLM virtual key used by the agent service."
  type        = string
  sensitive   = true
}

variable "litellm_ui_username" {
  type    = string
  default = "admin"
}

variable "litellm_ui_password" {
  type      = string
  sensitive = true
}

variable "store_model_in_db" {
  type    = bool
  default = true
}

variable "litellm_store_prompts_in_logs" {
  type    = bool
  default = false
}

variable "anthropic_api_key" {
  type      = string
  sensitive = true
  default   = ""
}

variable "openai_api_key" {
  type      = string
  sensitive = true
  default   = ""
}

variable "gemini_api_key" {
  type      = string
  sensitive = true
  default   = ""
}

variable "openrouter_api_key" {
  type      = string
  sensitive = true
  default   = ""
}

variable "fireworks_api_key" {
  type      = string
  sensitive = true
  default   = ""
}

variable "agent_cpu" {
  type    = string
  default = "500m"
}

variable "agent_memory" {
  type    = string
  default = "512Mi"
}

variable "agent_min_instances" {
  type    = number
  default = 0
}

variable "agent_max_instances" {
  type    = number
  default = 1
}

variable "litellm_cpu" {
  type    = string
  default = "1"
}

variable "litellm_memory" {
  type    = string
  default = "2Gi"
}

variable "litellm_min_instances" {
  type    = number
  default = 0
}

variable "litellm_max_instances" {
  type    = number
  default = 1
}

variable "allow_unauthenticated_agent" {
  type    = bool
  default = false
}

variable "allow_unauthenticated_litellm" {
  type    = bool
  default = true
}
