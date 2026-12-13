data "google_active_folder" "env" {
  display_name = "fldr-${var.env}"
  parent       = "organizations/${var.org_id}"
}

resource "random_id" "suffix" {
  byte_length = 2
}

# One project per environment for the app platform
resource "google_project" "platform" {
  name                = "${var.env}-platform"
  project_id          = "prj-${var.env}-platform-${random_id.suffix.hex}"
  folder_id           = data.google_active_folder.env.name
  billing_account     = var.billing_id
  auto_create_network = false
  deletion_policy     = var.env == "prod" ? "PREVENT" : "DELETE"
}

resource "google_project_service" "apis" {
  for_each = toset([
    "compute.googleapis.com",
    "container.googleapis.com",
    "cloudkms.googleapis.com",
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "secretmanager.googleapis.com",
    "binaryauthorization.googleapis.com",
    "logging.googleapis.com",
    "monitoring.googleapis.com",
  ])
  project            = google_project.platform.project_id
  service            = each.value
  disable_on_destroy = false
}

locals {
  project_id     = google_project.platform.project_id
  project_number = google_project.platform.number
  # Google-managed service agents that need to use our CMEK keys
  gke_agent     = "serviceAccount:service-${local.project_number}@container-engine-robot.iam.gserviceaccount.com"
  compute_agent = "serviceAccount:service-${local.project_number}@compute-system.iam.gserviceaccount.com"
}
