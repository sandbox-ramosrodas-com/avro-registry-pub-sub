# Discovers every Avro schema under var.schemas_dir and deploys a matching
# (google_pubsub_schema, google_pubsub_topic) pair for each one. Adding a new
# domain/event file here and re-running `terraform apply` is enough to ship it -
# no resource block needs to be hand-written per event.
#
# Naming: <domain>-<event>-<version>, e.g. schemas/payment/PaymentAuthorized.v1.avsc
# -> "payment-authorized-v1". The domain segment is dropped from the event part
# when the event name already starts with it, to avoid stutter (PaymentAuthorized
# in the payment/ domain -> "payment-authorized-v1", not "payment-payment-authorized-v1").
# Events that legitimately cross domains keep the full name, e.g.
# schemas/booking/PaymentRequired.v1.avsc -> "booking-payment-required-v1".
#
# Schema evolution: editing a schema file in place (adding an optional field with
# a default, widening a type per Avro resolution rules, etc.) updates the
# `definition` of the existing google_pubsub_schema resource, which Pub/Sub
# records as a new *revision* of the same schema (up to 20 revisions are kept) -
# it does not replace the resource. The topic's schema_settings intentionally
# leaves first_revision_id/last_revision_id unset so it validates incoming
# messages against ANY committed revision, old or new. That's what lets
# publishers and subscribers roll forward independently during a migration.
#
# A breaking change (removing a field, tightening a type, renaming something
# consumers depend on) should ship as a new file with an incremented version
# suffix (.v2.avsc), which this module turns into a brand new schema + topic
# pair rather than mutating the v1 ones - old consumers keep reading v1
# unaffected.
#
# Note: Pub/Sub does not enforce a Confluent-style BACKWARD/FORWARD/FULL
# compatibility mode when a new revision is committed - it only checks that the
# definition itself is well-formed Avro. Compatibility across revisions is a
# convention enforced by review + Avro's own reader/writer resolution rules
# (this is why event_version has a default, and why fields like `reason` are
# left as plain strings instead of enums in the source schemas). Treat schema
# review as part of the PR process, not something this module can gate for you.

locals {
  schemas_root = "${path.module}/${var.schemas_dir}"

  # Paths relative to schemas_root, e.g. "booking/BookingConfirmed.v1.avsc"
  schema_files = fileset(local.schemas_root, "**/*.avsc")

  schema_meta = {
    for f in local.schema_files : f => {
      domain      = split("/", f)[0]
      event_name  = split(".", basename(f))[0]
      version     = split(".", basename(f))[1]
      event_kebab = lower(replace(split(".", basename(f))[0], "/([a-z0-9])([A-Z])/", "$1-$2"))
    }
  }

  # domain + event, with the event's leading domain word deduped away
  schemas = {
    for f, m in local.schema_meta :
    "${m.domain}-${startswith(m.event_kebab, "${m.domain}-") ? substr(m.event_kebab, length(m.domain) + 1, -1) : m.event_kebab}-${m.version}" => merge(m, {
      file = "${local.schemas_root}/${f}"
    })
  }
}

resource "google_pubsub_schema" "this" {
  for_each = local.schemas

  project    = var.project_id
  name       = each.key
  type       = "AVRO"
  definition = file(each.value.file)
}

resource "google_pubsub_topic" "this" {
  for_each = local.schemas

  project = var.project_id
  name    = each.key

  schema_settings {
    schema   = "projects/${var.project_id}/schemas/${google_pubsub_schema.this[each.key].name}"
    encoding = var.message_encoding
  }

  labels = {
    domain  = each.value.domain
    event   = each.value.event_kebab
    version = each.value.version
  }
}
