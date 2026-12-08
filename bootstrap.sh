#!/usr/bin/env bash
# Idempotent org bootstrap. Run as breakglass@. Safe to re-run. Terraform owns everything after this.
set -euo pipefail
source "$HOME/.lab-env"
: "${DOMAIN:?}" "${ORG_ID:?}" "${BILLING_ID:?}" "${SEED_PROJECT:?}" "${ADMIN_PROJECT:?}"
REGION="${REGION:-us-east1}"
TF_SA="sa-terraform@${SEED_PROJECT}.iam.gserviceaccount.com"
BUCKET="gs://${SEED_PROJECT}-tfstate"
GROUPS="gcp-organization-admins gcp-billing-admins gcp-security-admins gcp-platform-engineers"
ORG_ROLES="roles/resourcemanager.organizationAdmin roles/resourcemanager.folderAdmin roles/resourcemanager.projectCreator roles/orgpolicy.policyAdmin roles/iam.securityAdmin roles/logging.admin"
quiet() { "$@" >/dev/null 2>&1; }
log() { printf '\n==> %s\n' "$*"; }
bind_org() { gcloud organizations add-iam-policy-binding "$ORG_ID" --member="$1" --role="$2" --condition=None --quiet >/dev/null; }

log "Groups and membership"
export CLOUDSDK_CORE_PROJECT="$ADMIN_PROJECT"
for G in $GROUPS; do
  quiet gcloud identity groups describe "$G@$DOMAIN" || gcloud identity groups create "$G@$DOMAIN" \
    --organization="$DOMAIN" --display-name="$G" --labels="cloudidentity.googleapis.com/groups.discussion_forum"
  quiet gcloud identity groups memberships add --group-email="$G@$DOMAIN" --member-email="hubert@$DOMAIN" || true
done

log "Org IAM via groups only"
for R in $ORG_ROLES; do bind_org "group:gcp-organization-admins@$DOMAIN" "$R"; done
for R in roles/securitycenter.admin roles/accesscontextmanager.policyAdmin; do bind_org "group:gcp-security-admins@$DOMAIN" "$R"; done
gcloud billing accounts add-iam-policy-binding "$BILLING_ID" --member="group:gcp-billing-admins@$DOMAIN" --role=roles/billing.admin >/dev/null
gcloud billing accounts add-iam-policy-binding "$BILLING_ID" --member="group:gcp-organization-admins@$DOMAIN" --role=roles/billing.user >/dev/null

log "Remove default domain-wide grants"
for R in roles/resourcemanager.projectCreator roles/billing.creator; do
  quiet gcloud organizations remove-iam-policy-binding "$ORG_ID" --member="domain:$DOMAIN" --role="$R" --condition=None || true
done

log "Seed project"
quiet gcloud projects describe "$SEED_PROJECT" || gcloud projects create "$SEED_PROJECT" --organization="$ORG_ID" --name="seed"
gcloud billing projects link "$SEED_PROJECT" --billing-account="$BILLING_ID" >/dev/null
export CLOUDSDK_CORE_PROJECT="$SEED_PROJECT"
gcloud services enable cloudresourcemanager.googleapis.com cloudbilling.googleapis.com billingbudgets.googleapis.com \
  iam.googleapis.com iamcredentials.googleapis.com serviceusage.googleapis.com orgpolicy.googleapis.com \
  logging.googleapis.com storage.googleapis.com cloudkms.googleapis.com cloudasset.googleapis.com \
  accesscontextmanager.googleapis.com securitycenter.googleapis.com cloudidentity.googleapis.com

log "Terraform state bucket"
quiet gcloud storage buckets describe "$BUCKET" || gcloud storage buckets create "$BUCKET" \
  --location="$REGION" --uniform-bucket-level-access --public-access-prevention
gcloud storage buckets update "$BUCKET" --versioning >/dev/null

log "Terraform service account (keyless, impersonated)"
quiet gcloud iam service-accounts describe "$TF_SA" || gcloud iam service-accounts create sa-terraform --display-name="Terraform org automation"
for R in $ORG_ROLES roles/securitycenter.admin roles/accesscontextmanager.policyAdmin; do bind_org "serviceAccount:$TF_SA" "$R"; done
gcloud billing accounts add-iam-policy-binding "$BILLING_ID" --member="serviceAccount:$TF_SA" --role=roles/billing.user >/dev/null
gcloud storage buckets add-iam-policy-binding "$BUCKET" --member="serviceAccount:$TF_SA" --role=roles/storage.objectAdmin >/dev/null
gcloud iam service-accounts add-iam-policy-binding "$TF_SA" --member="group:gcp-organization-admins@$DOMAIN" \
  --role=roles/iam.serviceAccountTokenCreator >/dev/null

log "Budget alert"
gcloud billing budgets list --billing-account="$BILLING_ID" --format="value(displayName)" | grep -qx lab-monthly || \
  gcloud billing budgets create --billing-account="$BILLING_ID" --display-name=lab-monthly --budget-amount=20USD \
    --threshold-rule=percent=0.25 --threshold-rule=percent=0.5 --threshold-rule=percent=0.9

log "Bootstrap complete. Terraform owns everything from here."