resource "google_folder" "env" {
  for_each            = toset(["common", "dev", "test", "prod"])
  display_name        = "fldr-${each.key}"
  parent              = "organizations/${var.org_id}"
  deletion_protection = false # lab only; keep true at work
}

locals {
  enforced = [
    "iam.disableServiceAccountKeyCreation",
    "storage.publicAccessPrevention",
    "storage.uniformBucketLevelAccess",
    "compute.skipDefaultNetworkCreation",
    "compute.requireOsLogin",
    "compute.requireShieldedVm",
    # Stops default compute/App Engine SAs being auto-granted Editor
    "iam.automaticIamGrantsForDefaultServiceAccounts",
  ]
}

resource "google_org_policy_policy" "enforce" {
  for_each = toset(local.enforced)
  name     = "organizations/${var.org_id}/policies/${each.value}"
  parent   = "organizations/${var.org_id}"
  spec {
    rules { enforce = "TRUE" }
  }
}

resource "google_org_policy_policy" "no_external_ip" {
  name   = "organizations/${var.org_id}/policies/compute.vmExternalIpAccess"
  parent = "organizations/${var.org_id}"
  spec {
    rules { deny_all = "TRUE" }
  }
}

resource "google_org_policy_policy" "us_only" {
  name   = "organizations/${var.org_id}/policies/gcp.resourceLocations"
  parent = "organizations/${var.org_id}"
  spec {
    rules {
      values { allowed_values = ["in:us-locations"] }
    }
  }
}
