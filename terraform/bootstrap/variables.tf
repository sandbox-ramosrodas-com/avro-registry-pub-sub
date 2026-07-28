variable "project_id" {
  description = "GCP project ID that hosts the Workload Identity Pool, deploy service account, and Terraform state bucket."
  type        = string
}

variable "github_repository" {
  description = "GitHub repo allowed to assume the deploy service account, as \"org/repo\". Only OIDC tokens minted for workflow runs in this exact repo can authenticate."
  type        = string
  default     = "sandbox-ramosrodas-com/avro-registry-pub-sub"
}

variable "state_bucket_location" {
  description = "GCS location for the Terraform state bucket used by terraform/ (the schema deploy config)."
  type        = string
  default     = "US-CENTRAL1"
}

variable "pool_id" {
  description = "ID for the Workload Identity Pool."
  type        = string
  default     = "github-actions-pool"
}

variable "provider_id" {
  description = "ID for the Workload Identity Pool Provider."
  type        = string
  default     = "github-actions-oidc"
}

variable "deployer_service_account_id" {
  description = "Account ID (before @<project>.iam.gserviceaccount.com) for the Pub/Sub schema deploy service account."
  type        = string
  default     = "pubsub-schemas-deployer"
}
