# CMEK keys for this environment. Keys cannot be deleted in GCP, only their
# versions destroyed, so prevent_destroy guards against losing data access.
resource "google_kms_key_ring" "platform" {
  name       = "kr-${var.env}-platform"
  project    = local.project_id
  location   = var.region
  depends_on = [google_project_service.apis]
}

resource "google_kms_crypto_key" "keys" {
  for_each = {
    gke-secrets  = "Kubernetes Secrets in etcd (application-layer encryption)"
    disks        = "Node boot disks and persistent volumes"
    vault-unseal = "Vault auto-unseal"
  }
  name            = "ck-${each.key}"
  key_ring        = google_kms_key_ring.platform.id
  rotation_period = "7776000s" # 90 days
  labels          = { purpose = each.key }

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_kms_crypto_key_iam_member" "gke_secrets" {
  crypto_key_id = google_kms_crypto_key.keys["gke-secrets"].id
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = local.gke_agent
  depends_on    = [google_project_service.apis]
}

resource "google_kms_crypto_key_iam_member" "disks" {
  crypto_key_id = google_kms_crypto_key.keys["disks"].id
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = local.compute_agent
  depends_on    = [google_project_service.apis]
}

# Vault: encrypt/decrypt with the unseal key, and read its metadata. Nothing else.
resource "google_kms_crypto_key_iam_member" "vault_unseal" {
  for_each      = toset(["roles/cloudkms.cryptoKeyEncrypterDecrypter", "roles/cloudkms.viewer"])
  crypto_key_id = google_kms_crypto_key.keys["vault-unseal"].id
  role          = each.value
  member        = google_service_account.vault.member
}
