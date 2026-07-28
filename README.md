# avro-registy-pub-sub

Avro event schemas, deployed to Google Cloud Pub/Sub as topics with schema
validation, via Terraform run in GitHub Actions.

## Layout

- `schemas/<domain>/<EventName>.v<N>.avsc` - source of truth. One file per
  event type; editing a file in place ships a new schema *revision* (additive,
  compatible changes), adding a `.v2.avsc` file ships a new major version
  (breaking changes) as a separate schema + topic.
- `terraform/` - deploys every file under `schemas/` as a
  `google_pubsub_schema` + `google_pubsub_topic` pair. See
  `terraform/main.tf` for the naming convention and schema-evolution notes.
- `terraform/bootstrap/` - one-time, manually-applied setup (state bucket,
  Workload Identity Federation, deploy service account). See its `README.md`.
- `.github/workflows/terraform-pubsub-schemas.yml` - CI/CD, three jobs on every
  PR touching `schemas/**` or `terraform/*.tf`:
  1. `schema-check` - for each `.avsc` file *edited in place* (same filename
     on both sides), checks BACKWARD compatibility against its version on
     `main` using Apache Avro's own `SchemaCompatibility` class (see
     `.github/scripts/CheckAvroCompatibility.java`). Blocks the PR if an
     existing schema would break consumers still reading the old shape.
  2. `plan` - posts the Terraform diff as a PR comment.
  3. `apply` - runs automatically on merge to `main`.

## Adding or changing an event

1. Add/edit a `.avsc` file under `schemas/<domain>/`. Keep new fields optional
   with a default so existing revisions stay readable (Avro schema
   resolution) - see `terraform/main.tf` for why this matters and what
   Pub/Sub does and doesn't enforce about compatibility on its own.
2. Open a PR. `schema-check` fails the build if the edit isn't backward
   compatible; `plan` comments the Terraform diff.
3. Merge to `main` - `apply` runs automatically. There's no manual approval
   gate on apply, so branch protection requiring the `schema-check` and
   `plan` checks to pass is what guards production (see
   `terraform/bootstrap/README.md`).

Shipping a breaking change on purpose (removing a field, tightening a type)
means a new file, e.g. `BookingConfirmed.v2.avsc` - `schema-check` only
compares files with a filename match on both sides, so a new version file has
nothing to fail against; it becomes a brand new schema + topic instead of
mutating the old one.

## First-time setup

Before CI can run, someone with GCP admin access applies
`terraform/bootstrap/` once by hand and sets three GitHub repo variables.
Full steps: `terraform/bootstrap/README.md`.
