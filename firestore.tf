data "ns_connection" "firestore" {
  name     = "firestore"
  contract = "datastore/gcp/firestore"
}

locals {
  database_name    = data.ns_connection.firestore.outputs.database_name
  database_project = data.ns_connection.firestore.outputs.project_id
}

// Configure a TTL policy so documents in this collection are automatically
// deleted once their timestamp field (`ttl_field`) elapses. This makes the
// collection usable as a key=value store with expiration:
//   collection: var.collection
//     document <key>:
//       value:        <your value>
//       <ttl_field>:  <Timestamp>   ← document is purged after this passes
//
// Note: Firestore purges expired documents within ~24-72 hours of expiration,
// not at the exact instant. Apps needing strict semantics should also filter
// on `<ttl_field> > now` at read time.
resource "google_firestore_field" "ttl" {
  count = var.enable_ttl ? 1 : 0

  project    = local.database_project
  database   = local.database_name
  collection = var.collection
  field      = var.ttl_field

  ttl_config {}
}
