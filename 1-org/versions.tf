terraform {
  required_version = ">= 1.9"
  required_providers {
    google = { source = "hashicorp/google", version = ">= 6.0" }
  }
  backend "gcs" { prefix = "1-org" }
}

provider "google" {
  # Explicit, so an empty GOOGLE_IMPERSONATE_SERVICE_ACCOUNT can never
  # silently fall back to the human's own credentials.
  impersonate_service_account = "sa-terraform@${var.seed_project}.iam.gserviceaccount.com"
  billing_project             = var.seed_project
  user_project_override       = true
}
