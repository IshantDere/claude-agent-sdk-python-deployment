output "agent_url" {
  value = google_cloud_run_v2_service.agent.uri
}

output "litellm_url" {
  value = google_cloud_run_v2_service.litellm.uri
}

output "cloud_sql_connection_name" {
  value       = var.create_cloud_sql ? google_sql_database_instance.postgres[0].connection_name : null
  description = "Cloud SQL instance connection name used by Cloud Run."
}
