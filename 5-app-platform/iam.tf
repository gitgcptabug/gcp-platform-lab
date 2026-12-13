# Dedicated, minimal node identity (never the default compute SA)
resource "google_service_account" "gke_node" {
  account_id   = "sa-gke-node-${var.env}"
  display_name = "GKE nodes (${var.env})"
  project      = local.project_id
  depends_on   = [google_project_service.apis]
}

resource "google_project_iam_member" "gke_node" {
  for_each = toset([
    "roles/container.defaultNodeServiceAccount", # logs, metrics, metadata
    "roles/artifactregistry.reader",
  ])
  project = local.project_id
  role    = each.value
  member  = google_service_account.gke_node.member
}

# Vault's Google identity, used only via GKE Workload Identity (no keys)
resource "google_service_account" "vault" {
  account_id   = "sa-vault-${var.env}"
  display_name = "Vault server (${var.env})"
  project      = local.project_id
  depends_on   = [google_project_service.apis]
}

resource "google_service_account_iam_member" "vault_workload_identity" {
  service_account_id = google_service_account.vault.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${local.project_id}.svc.id.goog[vault/vault]"
  depends_on         = [google_container_cluster.gke] # workload pool must exist
}

# Example app identity. Vault's GCP secrets engine mints short-lived tokens
# for it (impersonated_account mode). Vault can impersonate this SA only.
resource "google_service_account" "app" {
  account_id   = "sa-app-${var.env}"
  display_name = "Sample application (${var.env})"
  project      = local.project_id
  depends_on   = [google_project_service.apis]
}

resource "google_service_account_iam_member" "vault_mints_app_tokens" {
  service_account_id = google_service_account.app.name
  role               = "roles/iam.serviceAccountTokenCreator"
  member             = google_service_account.vault.member
}
