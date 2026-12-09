output "project_id" {
  value = local.project_id
}

output "cluster_name" {
  value = google_container_cluster.gke.name
}

output "cluster_zone" {
  value = var.zone
}

output "node_pool" {
  value = google_container_node_pool.main.name
}

output "get_credentials" {
  description = "Connect kubectl via the IAM-authenticated DNS endpoint"
  value       = "gcloud container clusters get-credentials ${google_container_cluster.gke.name} --zone ${var.zone} --project ${local.project_id} --dns-endpoint"
}

output "vault_service_account" {
  value = google_service_account.vault.email
}

output "vault_unseal_key" {
  value = google_kms_crypto_key.keys["vault-unseal"].id
}

output "disk_kms_key" {
  description = "For the CMEK StorageClass used by Postgres and Vault volumes"
  value       = google_kms_crypto_key.keys["disks"].id
}

output "app_service_account" {
  value = google_service_account.app.email
}
