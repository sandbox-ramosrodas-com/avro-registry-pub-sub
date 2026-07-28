# Bootstrap

One-time setup, applied manually by a human with their own `gcloud` credentials
(never by CI). Creates the things CI needs to exist before it can run:

- The GCS bucket that `terraform/` (the schema deploy config) uses as its backend.
- A Workload Identity Pool + OIDC provider trusting GitHub Actions tokens,
  scoped to `eliasramos610/avro-registy-pub-sub` only.
- A deploy service account (`pubsub-schemas-deployer`) that GitHub Actions
  impersonates via that pool - no JSON key ever exists.
- IAM: the deployer gets `roles/pubsub.editor` on the project and
  `roles/storage.objectAdmin` on just the state bucket. It cannot modify IAM,
  so a compromised workflow run can't widen its own access.

This config keeps its own **local** state - it creates the state bucket used
by everything else, so it can't back itself with that bucket. Keep
`terraform.tfstate` somewhere safe after applying (it is git-ignored); if you
lose it, `terraform import` the resources back in rather than re-running
`apply` blind.

## Apply

Requires roles on `test-demo-elias` sufficient to create service accounts,
IAM bindings, workload identity pools, and storage buckets (e.g. `roles/owner`
or the narrower equivalents).

```sh
cd terraform/bootstrap
terraform init
terraform plan  -var="project_id=test-demo-elias"
terraform apply -var="project_id=test-demo-elias"
```

## Wire up GitHub

Read the outputs:

```sh
terraform output -raw workload_identity_provider
terraform output -raw deployer_service_account_email
```

In the GitHub repo (`eliasramos610/avro-registy-pub-sub`) →
**Settings → Secrets and variables → Actions → Variables**, add:

| Variable | Value |
|---|---|
| `GCP_PROJECT_ID` | `test-demo-elias` |
| `GCP_WORKLOAD_IDENTITY_PROVIDER` | output of `workload_identity_provider` above |
| `GCP_SERVICE_ACCOUNT` | output of `deployer_service_account_email` above |

None of these are secret - that's the point of Workload Identity Federation.
They're repo *variables*, not *secrets*.

Then, in **Settings → Branches**, add a protection rule for `main` requiring
the `schema-check` and `plan` jobs as required status checks. The workflow
applies automatically on every push to `main` with no manual approval step,
so these checks are what stop an incompatible schema or a broken/unreviewed
Terraform change from merging in the first place.
