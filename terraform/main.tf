terraform {
  required_version = ">= 1.6.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

data "google_project" "current" {
  project_id = var.project_id
}

locals {
  agent_anthropic_base_url = var.anthropic_base_url != "" ? var.anthropic_base_url : google_cloud_run_v2_service.litellm.uri
  cloud_sql_database_url   = var.create_cloud_sql ? "postgresql://${var.cloud_sql_database_user}:${random_password.cloud_sql_database_password[0].result}@localhost:5432/${var.cloud_sql_database_name}?host=/cloudsql/${google_sql_database_instance.postgres[0].connection_name}" : ""
  agent_database_url       = var.database_url != "" ? var.database_url : local.cloud_sql_database_url
  litellm_database_url     = var.litellm_database_url != "" ? var.litellm_database_url : local.cloud_sql_database_url
}

resource "google_project_service" "sqladmin" {
  count              = var.create_cloud_sql ? 1 : 0
  project            = var.project_id
  service            = "sqladmin.googleapis.com"
  disable_on_destroy = false
}

resource "random_password" "cloud_sql_database_password" {
  count   = var.create_cloud_sql ? 1 : 0
  length  = 24
  special = false
}

resource "google_sql_database_instance" "postgres" {
  count               = var.create_cloud_sql ? 1 : 0
  name                = var.cloud_sql_instance_name
  project             = var.project_id
  region              = var.region
  database_version    = var.cloud_sql_database_version
  deletion_protection = var.cloud_sql_deletion_protection

  settings {
    tier              = var.cloud_sql_tier
    availability_type = "ZONAL"
    disk_type         = "PD_HDD"
    disk_size         = var.cloud_sql_disk_size_gb
    disk_autoresize   = true
    edition           = "ENTERPRISE"

    backup_configuration {
      enabled = false
    }

    ip_configuration {
      ipv4_enabled = true
    }
  }

  depends_on = [google_project_service.sqladmin]
}

resource "google_sql_database" "app" {
  count    = var.create_cloud_sql ? 1 : 0
  name     = var.cloud_sql_database_name
  instance = google_sql_database_instance.postgres[0].name
  project  = var.project_id
}

resource "google_sql_user" "app" {
  count    = var.create_cloud_sql ? 1 : 0
  name     = var.cloud_sql_database_user
  instance = google_sql_database_instance.postgres[0].name
  project  = var.project_id
  password = random_password.cloud_sql_database_password[0].result
}

resource "google_project_iam_member" "cloud_run_cloud_sql_client" {
  count   = var.create_cloud_sql ? 1 : 0
  project = var.project_id
  role    = "roles/cloudsql.client"
  member  = "serviceAccount:${data.google_project.current.number}-compute@developer.gserviceaccount.com"
}

resource "google_cloud_run_v2_service" "litellm" {
  name                = var.litellm_service_name
  location            = var.region
  deletion_protection = var.cloud_run_deletion_protection

  template {
    dynamic "volumes" {
      for_each = var.create_cloud_sql ? [1] : []

      content {
        name = "cloudsql"

        cloud_sql_instance {
          instances = [google_sql_database_instance.postgres[0].connection_name]
        }
      }
    }

    scaling {
      min_instance_count = var.litellm_min_instances
      max_instance_count = var.litellm_max_instances
    }

    containers {
      image = var.litellm_image

      ports {
        container_port = 4000
      }

      startup_probe {
        initial_delay_seconds = 0
        timeout_seconds       = 5
        period_seconds        = 10
        failure_threshold     = 30

        tcp_socket {
          port = 4000
        }
      }

      resources {
        limits = {
          cpu    = var.litellm_cpu
          memory = var.litellm_memory
        }
        cpu_idle = true
      }

      env {
        name  = "DATABASE_URL"
        value = local.litellm_database_url
      }

      env {
        name  = "LITELLM_MASTER_KEY"
        value = var.litellm_master_key
      }

      env {
        name  = "UI_USERNAME"
        value = var.litellm_ui_username
      }

      env {
        name  = "UI_PASSWORD"
        value = var.litellm_ui_password
      }

      env {
        name  = "STORE_MODEL_IN_DB"
        value = tostring(var.store_model_in_db)
      }

      env {
        name  = "LITELLM_STORE_PROMPTS_IN_LOGS"
        value = tostring(var.litellm_store_prompts_in_logs)
      }

      env {
        name  = "LITELLM_MODEL"
        value = var.litellm_model
      }

      env {
        name  = "ANTHROPIC_API_KEY"
        value = var.anthropic_api_key
      }

      env {
        name  = "OPENAI_API_KEY"
        value = var.openai_api_key
      }

      env {
        name  = "GEMINI_API_KEY"
        value = var.gemini_api_key
      }

      env {
        name  = "OPENROUTER_API_KEY"
        value = var.openrouter_api_key
      }

      env {
        name  = "FIREWORKS_API_KEY"
        value = var.fireworks_api_key
      }

      dynamic "volume_mounts" {
        for_each = var.create_cloud_sql ? [1] : []

        content {
          name       = "cloudsql"
          mount_path = "/cloudsql"
        }
      }
    }
  }

  depends_on = [
    google_project_iam_member.cloud_run_cloud_sql_client,
    google_sql_database.app,
    google_sql_user.app,
  ]
}

resource "google_cloud_run_v2_service" "agent" {
  name                = var.agent_service_name
  location            = var.region
  deletion_protection = var.cloud_run_deletion_protection

  template {
    dynamic "volumes" {
      for_each = var.create_cloud_sql ? [1] : []

      content {
        name = "cloudsql"

        cloud_sql_instance {
          instances = [google_sql_database_instance.postgres[0].connection_name]
        }
      }
    }

    scaling {
      min_instance_count = var.agent_min_instances
      max_instance_count = var.agent_max_instances
    }

    containers {
      image = var.agent_image

      ports {
        container_port = 3000
      }

      resources {
        limits = {
          cpu    = var.agent_cpu
          memory = var.agent_memory
        }
        cpu_idle = true
      }

      env {
        name  = "AGENT_PERMISSION_MODE"
        value = var.agent_permission_mode
      }

      env {
        name  = "AGENT_MAX_TURNS"
        value = tostring(var.agent_max_turns)
      }

      env {
        name  = "AGENT_TOOLS"
        value = var.agent_tools
      }

      env {
        name  = "AGENT_ALLOWED_TOOLS"
        value = var.agent_allowed_tools
      }

      env {
        name  = "AGENT_WORKDIR"
        value = var.agent_workdir
      }

      env {
        name  = "ANTHROPIC_BASE_URL"
        value = local.agent_anthropic_base_url
      }

      env {
        name  = "ANTHROPIC_API_KEY"
        value = var.litellm_virtual_key
      }

      env {
        name  = "ANTHROPIC_AUTH_TOKEN"
        value = var.litellm_virtual_key
      }

      env {
        name  = "LITELLM_VIRTUAL_KEY"
        value = var.litellm_virtual_key
      }

      env {
        name  = "LITELLM_MODEL"
        value = var.litellm_model
      }

      env {
        name  = "DATABASE_URL"
        value = local.agent_database_url
      }

      dynamic "volume_mounts" {
        for_each = var.create_cloud_sql ? [1] : []

        content {
          name       = "cloudsql"
          mount_path = "/cloudsql"
        }
      }
    }
  }

  depends_on = [
    google_cloud_run_v2_service.litellm,
    google_project_iam_member.cloud_run_cloud_sql_client,
    google_sql_database.app,
    google_sql_user.app,
  ]
}

resource "google_cloud_run_v2_service_iam_member" "agent_public" {
  count    = var.allow_unauthenticated_agent ? 1 : 0
  project  = var.project_id
  location = google_cloud_run_v2_service.agent.location
  name     = google_cloud_run_v2_service.agent.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}

resource "google_cloud_run_v2_service_iam_member" "litellm_public" {
  count    = var.allow_unauthenticated_litellm ? 1 : 0
  project  = var.project_id
  location = google_cloud_run_v2_service.litellm.location
  name     = google_cloud_run_v2_service.litellm.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}
