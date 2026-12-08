terraform {
  required_version = ">= 1.9"
  required_providers {
    google = { source = "hashicorp/google", version = ">= 6.0" }
  }
  backend "gcs" { prefix = "1-org" }
}

provider "google" {
  billing_project       = var.seed_project
  user_project_override = true
}
