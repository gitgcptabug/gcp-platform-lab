# Org-level IDs come from TF_VAR_* in ~/.lab-env (never committed)
variable "org_id" {
  description = "Numeric GCP organization ID"
  type        = string
}

variable "seed_project" {
  description = "Seed project used for API quota and billing"
  type        = string
}

variable "billing_id" {
  description = "Billing account ID for new projects"
  type        = string
}

# Per-environment values come from envs/<env>.tfvars
variable "env" {
  description = "Environment name"
  type        = string
  validation {
    condition     = contains(["dev", "test", "prod"], var.env)
    error_message = "env must be dev, test or prod."
  }
}

variable "region" {
  description = "Region for regional resources"
  type        = string
  default     = "us-east1"
  validation {
    condition     = can(regex("^us-[a-z]+[0-9]+$", var.region))
    error_message = "Region must be a US region (e.g. us-east1)."
  }
}

variable "zone" {
  description = "Zone for the zonal GKE cluster (zonal = covered by GKE free tier)"
  type        = string
  default     = "us-east1-b"
  validation {
    condition     = can(regex("^us-[a-z]+[0-9]+-[a-z]$", var.zone))
    error_message = "Zone must be in a US region (e.g. us-east1-b)."
  }
}

variable "subnet_cidr" {
  description = "Primary range for GKE nodes"
  type        = string
}

variable "pods_cidr" {
  description = "Secondary range for pods"
  type        = string
}

variable "services_cidr" {
  description = "Secondary range for services"
  type        = string
}

variable "node_machine_type" {
  description = "Machine type for the node pool"
  type        = string
  default     = "e2-standard-2"
}

variable "node_spot" {
  description = "Use Spot VMs (cheap, can be reclaimed). True for dev only."
  type        = bool
  default     = false
}

variable "node_count" {
  description = "Initial node count. Day to day, scale with make dev-up / dev-down."
  type        = number
  default     = 0
}

variable "deletion_protection" {
  description = "Protect the GKE cluster from deletion"
  type        = bool
  default     = true
}
