variable "app_metadata" {
  description = <<EOF
Nullstone automatically injects metadata from the app module into this module through this variable.
This variable is a reserved variable for capabilities.
EOF

  type    = map(string)
  default = {}
}

locals {
  service_account_email = var.app_metadata["service_account_email"]
}

variable "collection" {
  type        = string
  default     = "cache"
  description = <<EOF
The name of the collection to provision in the attached Firestore database.
Firestore is schemaless, so the collection itself is created on first write;
this module provisions the TTL policy on the collection and grants the app access.
EOF
}

variable "enable_ttl" {
  type        = bool
  default     = true
  description = <<EOF
When enabled, creates a TTL (time-to-live) policy on this collection.
Firestore will automatically delete documents once the timestamp stored in `ttl_field` has passed.
EOF
}

variable "ttl_field" {
  type        = string
  default     = "expiresAt"
  description = <<EOF
The name of the timestamp field that drives expiration.
Set this field to a future timestamp on each document; Firestore deletes the document after it passes.
EOF
}

variable "read_only" {
  type        = bool
  default     = false
  description = <<EOF
Enable this to provide read-only access to the Firestore database.
This grants `roles/datastore.viewer` instead of `roles/datastore.user`,
allowing the app to read documents without modifying them.
EOF
}
