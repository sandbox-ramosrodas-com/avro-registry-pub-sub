output "schemas" {
  description = "Map of resource id => Pub/Sub schema name."
  value       = { for k, s in google_pubsub_schema.this : k => s.name }
}

output "topics" {
  description = "Map of resource id => Pub/Sub topic name."
  value       = { for k, t in google_pubsub_topic.this : k => t.name }
}

output "topic_schema_map" {
  description = "Map of topic name => (domain, event, version) it was generated from, for quick cross-reference against schemas/<domain>/<Event>.v<N>.avsc."
  value = {
    for k, m in local.schemas : k => {
      domain  = m.domain
      event   = m.event_name
      version = m.version
      source  = m.file
    }
  }
}
