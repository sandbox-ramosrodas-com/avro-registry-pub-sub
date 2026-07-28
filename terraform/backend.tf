# Bucket is created by terraform/bootstrap (see its README). Backend blocks
# can't reference variables, so this is intentionally hardcoded - update it
# if this ever moves to a different GCP project.
terraform {
  backend "gcs" {
    bucket = "test-demo-elias-tfstate"
    prefix = "pubsub-schemas"
  }
}
