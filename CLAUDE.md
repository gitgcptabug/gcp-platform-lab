# gcp-platform-lab

Bank-style GCP platform built with Terraform. Security first, everything as code.

## Rules
- Never run terraform apply, destroy, import, or state changes. CI (or the human) applies after review.
- Never read *.tfstate, tfplan, ~/.config/gcloud, ~/.ssh, ~/.lab-env, or any credential file.
- No service account keys, ever. Auth is Workload Identity Federation (CI) or impersonation (laptop).
- Every change: branch, terraform fmt, validate, plan, destroy check, then a pull request.
- Least privilege: grant roles to groups, never individuals. Prefer predefined roles over basic roles.
- New resources: label managed-by=terraform, US regions only, CMEK where supported, no public access.

## Layout
- 1-org: folders and org policies
- 3-security: org audit log sink to a locked bucket (next: KMS, VPC Service Controls)
- 4-ai-platform: Vertex AI and Model Armor inside the perimeter (planned)
- bootstrap.sh: one-time, idempotent, run as breakglass

## Commands
- Init: terraform init -backend-config="bucket=${SEED_PROJECT}-tfstate"
- Plan: terraform plan -out=tfplan
- Destroy check: terraform show -json tfplan | jq -r '.resource_changes[] | select(.change.actions | index("delete")) | .address'
