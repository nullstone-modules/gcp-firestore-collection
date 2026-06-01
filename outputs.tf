output "env" {
  value = [
    {
      name  = "FIRESTORE_DATABASE"
      value = local.database_name
    },
    {
      name  = "FIRESTORE_COLLECTION"
      value = var.collection
    }
  ]
}
