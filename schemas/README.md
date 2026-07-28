# Event Schemas (Avro)

Source of truth for every event published between services. One folder per
publishing domain. Each file is `<EventName>.v<N>.avsc`.

Rules (full policy in PROJECT_PLAN.md §5):
- Additive-only changes (new optional fields with defaults) stay on the same
  version — still backward-compatible.
- Breaking changes get a new version file and a new Pub/Sub topic
  (`BookingCreated.v2`); the old version stays live until every consumer has
  migrated off it.
- The `schema-check` CI job validates compatibility on every PR touching
  this folder. The Terraform `pubsub` module reads these same files via
  `file()` to register the schema with Pub/Sub — one source of truth, never
  a hand-typed duplicate.

## Envelope convention

Every event schema repeats these four fields at the top, before its
domain-specific payload (Pub/Sub schemas must be self-contained, so this is
duplicated per file rather than shared by reference):

| Field | Type | Purpose |
|---|---|---|
| `event_id` | `string` | Unique id of this event instance (uuid). |
| `event_version` | `int`, default `1` | Matches the `.v<N>` suffix of the file. |
| `occurred_at` | `long`, `logicalType: timestamp-millis` | When the domain event occurred. |
| `correlation_id` | `string` | Ties every event in one booking saga together — propagate it end to end for tracing. |

Fields with a bounded set of values (e.g. a failure `reason`) are typed as
plain `string`, not Avro `enum` — adding a new allowed value to a string
field is backward-compatible; adding a symbol to an Avro enum is not.

## Current events (Stage B draft — pending review)

| Domain | Event |
|---|---|
| `user` | `UserRegistered.v1` |
| `booking` | `BookingCreated.v1`, `PaymentRequired.v1`, `BookingConfirmed.v1`, `ReleaseVehicleHold.v1` |
| `fleet` | `VehicleHeld.v1`, `VehicleNotAvailable.v1` |
| `payment` | `PaymentAuthorized.v1`, `PaymentAuthorizationFailed.v1`, `PaymentCaptured.v1` |
| `inspection` | `CheckInCompleted.v1`, `CheckOutCompleted.v1` |

Drafted for Stage B (DEVELOPMENT_LOG.md) — contracts get locked (reviewed +
merged) before service implementation (Stage C) begins.
