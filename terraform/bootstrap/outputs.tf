output "workload_identity_provider" {
  description = "Full resource name - set this as the GCP_WORKLOAD_IDENTITY_PROVIDER GitHub repo variable."
  value       = google_iam_workload_identity_pool_provider.github_actions.name
}

output "deployer_service_account_email" {
  description = "Set this as the GCP_SERVICE_ACCOUNT GitHub repo variable."
  value       = google_service_account.deployer.email
}

output "state_bucket" {
  description = "GCS bucket holding Terraform state for terraform/ (the schema deploy config). Matches the bucket hardcoded in terraform/backend.tf."
  value       = google_storage_bucket.tf_state.name
}
