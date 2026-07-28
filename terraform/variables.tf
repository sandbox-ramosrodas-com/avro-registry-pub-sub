variable "project_id" {
  description = "GCP project ID where the Pub/Sub topics and schemas are created."
  type        = string
}

variable "schemas_dir" {
  description = "Path to the Avro schema files, relative to this module. Expected layout: <schemas_dir>/<domain>/<EventName>.v<N>.avsc"
  type        = string
  default     = "../schemas"
}

variable "message_encoding" {
  description = "Wire encoding Pub/Sub validates published messages against."
  type        = string
  default     = "JSON"

  validation {
    condition     = contains(["JSON", "BINARY"], var.message_encoding)
    error_message = "message_encoding must be either \"JSON\" or \"BINARY\"."
  }
}
