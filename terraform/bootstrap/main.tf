# One-time, manually-applied setup for the CI/CD pipeline in terraform/.
# This is intentionally a separate Terraform config with its own (local)
# state: it creates the GCS bucket that terraform/'s state will live in, so
# it can't use that bucket as its own backend (nothing to point at until
# this config has already run once). See README.md in this directory for
# the apply steps and what to do with the outputs afterwards.

resource "google_project_service" "required" {
  for_each = toset([
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "sts.googleapis.com",
    "pubsub.googleapis.com",
    "storage.googleapis.com",
    "cloudresourcemanager.googleapis.com",
  ])

  project            = var.project_id
  service            = each.key
  disable_on_destroy = false
}

resource "google_storage_bucket" "tf_state" {
  name                        = "${var.project_id}-tfstate"
  project                     = var.project_id
  location                    = var.state_bucket_location
  uniform_bucket_level_access = true

  versioning {
    enabled = true
  }

  depends_on = [google_project_service.required]
}

resource "google_iam_workload_identity_pool" "github_actions" {
  project                   = var.project_id
  workload_identity_pool_id = var.pool_id
  display_name              = "GitHub Actions"
  description               = "Federates GitHub Actions OIDC tokens for CI/CD - no long-lived GCP keys stored in GitHub."

  depends_on = [google_project_service.required]
}

resource "google_iam_workload_identity_pool_provider" "github_actions" {
  project                            = var.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.github_actions.workload_identity_pool_id
  workload_identity_pool_provider_id = var.provider_id
  display_name                       = "GitHub Actions OIDC"

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.repository" = "assertion.repository"
    "attribute.ref"        = "assertion.ref"
  }

  # Scopes trust to this exact repo - a workflow in any other repo, fork included,
  # gets an OIDC token whose `repository` claim won't match and is rejected.
  attribute_condition = "assertion.repository == \"${var.github_repository}\""

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account" "deployer" {
  project      = var.project_id
  account_id   = var.deployer_service_account_id
  display_name = "Pub/Sub schema CI/CD deployer"
  description  = "Assumed via Workload Identity Federation by GitHub Actions runs in ${var.github_repository} to plan/apply terraform/."
}

# Lets the WIF principal (any workflow run in the trusted repo) impersonate
# the deploy service account - this is the actual authentication mechanism;
# there is no key file or secret to leak.
resource "google_service_account_iam_member" "wif_binding" {
  service_account_id = google_service_account.deployer.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github_actions.name}/attribute.repository/${var.github_repository}"
}

# Broad enough to create/update/delete schemas and topics; does not grant IAM
# management, so CI can't widen its own access.
resource "google_project_iam_member" "deployer_pubsub" {
  project = var.project_id
  role    = "roles/pubsub.editor"
  member  = "serviceAccount:${google_service_account.deployer.email}"
}

# Scoped to just the state bucket rather than project-wide storage access.
resource "google_storage_bucket_iam_member" "deployer_state_access" {
  bucket = google_storage_bucket.tf_state.name
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${google_service_account.deployer.email}"
}
