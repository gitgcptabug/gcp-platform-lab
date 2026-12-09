terraform {
  required_version = ">= 1.9"
  required_providers {
    google = { source = "hashicorp/google", version = "~> 8.12" }
    random = { source = "hashicorp/random", version = "~> 3.9" }
  }
  # bucket and prefix supplied at init, one state per environment:
  #   -backend-config="prefix=5-app-platform/${ENV}"
  backend "gcs" {}
}

provider "google" {
  # Explicit, so an empty GOOGLE_IMPERSONATE_SERVICE_ACCOUNT can never
  # silently fall back to the human's own credentials.
  impersonate_service_account = "sa-terraform@${var.seed_project}.iam.gserviceaccount.com"
  billing_project             = var.seed_project
  user_project_override       = true
  default_labels = {
    managed-by = "terraform"
    env        = var.env
  }
}
