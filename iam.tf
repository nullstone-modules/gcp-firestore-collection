locals {
  // Role granted on the database's project, but scoped to this specific
  // database via an IAM condition so the app cannot reach other Firestore
  // databases in the same project.
  role = var.read_only ? "roles/datastore.viewer" : "roles/datastore.user"

  // Firestore database resource path used by the IAM condition.
  database_resource = "projects/${local.database_project}/databases/${local.database_name}"
}

resource "google_project_iam_member" "firestore_access" {
  project = local.database_project
  role    = local.role
  member  = "serviceAccount:${local.service_account_email}"

  condition {
    title       = "scoped-to-${local.database_name}"
    description = "Restrict ${local.role} to the ${local.database_name} Firestore database"
    expression  = "resource.type == \"firestore.googleapis.com/Database\" && resource.name == \"${local.database_resource}\""
  }
}
