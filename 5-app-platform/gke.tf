# Zonal Standard cluster: management fee covered by the GKE free tier.
# Private nodes; control plane reachable only via the IAM-authenticated
# DNS endpoint (no public IP endpoint).
resource "google_container_cluster" "gke" {
  #checkov:skip=CKV_GCP_20:IP endpoints are disabled; the only endpoint is DNS and every call is IAM-authenticated
  #checkov:skip=CKV_GCP_12:Dataplane V2 (ADVANCED_DATAPATH) enforces NetworkPolicy natively; the Calico network_policy block conflicts with it
  #checkov:skip=CKV_GCP_65:Needs a gke-security-groups@ Google group; added with bootstrap.sh groups in a follow-up PR
  name                = "gke-${var.env}"
  project             = local.project_id
  location            = var.zone
  network             = google_compute_network.vpc.id
  subnetwork          = google_compute_subnetwork.gke.id
  deletion_protection = var.deletion_protection
  networking_mode     = "VPC_NATIVE"

  # Dataplane V2: enforces Kubernetes NetworkPolicy, no extra cost
  datapath_provider = "ADVANCED_DATAPATH"

  # Pod-to-pod traffic on the same node also shows in VPC flow logs
  enable_intranode_visibility = true

  # No long-lived client certificates; access is IAM only
  master_auth {
    client_certificate_config {
      issue_client_certificate = false
    }
  }

  remove_default_node_pool = true
  initial_node_count       = 1

  # Applies only to the temporary default pool; keeps it off the default SA
  node_config {
    service_account = google_service_account.gke_node.email
    oauth_scopes    = ["https://www.googleapis.com/auth/cloud-platform"]
    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }
    workload_metadata_config {
      mode = "GKE_METADATA"
    }
  }

  ip_allocation_policy {
    cluster_secondary_range_name  = "pods"
    services_secondary_range_name = "services"
  }

  private_cluster_config {
    enable_private_nodes = true
  }

  control_plane_endpoints_config {
    dns_endpoint_config {
      allow_external_traffic = true # still requires IAM; no IP allowlist to maintain
    }
    ip_endpoints_config {
      enabled = false
    }
  }

  workload_identity_config {
    workload_pool = "${local.project_id}.svc.id.goog"
  }

  database_encryption {
    state    = "ENCRYPTED"
    key_name = google_kms_crypto_key.keys["gke-secrets"].id
  }

  release_channel {
    channel = "REGULAR"
  }

  enable_shielded_nodes = true

  binary_authorization {
    evaluation_mode = "PROJECT_SINGLETON_POLICY_ENFORCE"
  }

  security_posture_config {
    mode               = "BASIC"
    vulnerability_mode = "VULNERABILITY_BASIC" # free tier
  }

  # System logs/metrics only, to stay inside the free allotment
  logging_config {
    enable_components = ["SYSTEM_COMPONENTS"]
  }
  monitoring_config {
    enable_components = ["SYSTEM_COMPONENTS"]
    managed_prometheus {
      enabled = false
    }
  }

  resource_labels = {
    managed-by = "terraform"
    env        = var.env
  }

  depends_on = [
    google_kms_crypto_key_iam_member.gke_secrets,
    google_kms_crypto_key_iam_member.disks,
    google_project_iam_member.gke_node,
  ]
}

resource "google_container_node_pool" "main" {
  name       = "np-${var.env}-main"
  project    = local.project_id
  location   = var.zone
  cluster    = google_container_cluster.gke.name
  node_count = var.node_count

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  upgrade_settings {
    max_surge       = 1
    max_unavailable = 0
  }

  node_config {
    machine_type      = var.node_machine_type
    spot              = var.node_spot
    disk_type         = "pd-balanced"
    disk_size_gb      = 30
    boot_disk_kms_key = google_kms_crypto_key.keys["disks"].id
    service_account   = google_service_account.gke_node.email
    oauth_scopes      = ["https://www.googleapis.com/auth/cloud-platform"]

    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }

    workload_metadata_config {
      mode = "GKE_METADATA" # pods get Workload Identity, never the node SA
    }

    metadata = {
      disable-legacy-endpoints = "true"
    }

    resource_labels = {
      managed-by = "terraform"
      env        = var.env
    }
  }

  # Day-to-day scaling is done with make dev-up / dev-down, not Terraform
  lifecycle {
    ignore_changes = [node_count]
  }
}

# Binary Authorization: start in dry-run (logs violations, blocks nothing).
# Flip enforcement_mode to ENFORCED_BLOCK_AND_AUDIT_LOG once images are known.
resource "google_binary_authorization_policy" "policy" {
  project                       = local.project_id
  global_policy_evaluation_mode = "ENABLE" # always allow Google system images

  admission_whitelist_patterns {
    name_pattern = "${var.region}-docker.pkg.dev/${local.project_id}/**"
  }
  admission_whitelist_patterns {
    name_pattern = "docker.io/hashicorp/*"
  }
  admission_whitelist_patterns {
    name_pattern = "ghcr.io/cloudnative-pg/*"
  }

  default_admission_rule {
    evaluation_mode  = "ALWAYS_DENY"
    enforcement_mode = "DRYRUN_AUDIT_LOG_ONLY"
  }

  depends_on = [google_project_service.apis]
}
