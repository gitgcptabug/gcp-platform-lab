# Usage: make init ENV=dev | make plan ENV=dev | make dev-up | make dev-down
ENV ?= dev
TF_SA = sa-terraform@$(SEED_PROJECT).iam.gserviceaccount.com

init:
	terraform init -reconfigure \
	  -backend-config="bucket=$(SEED_PROJECT)-tfstate" \
	  -backend-config="prefix=5-app-platform/$(ENV)" \
	  -backend-config="impersonate_service_account=$(TF_SA)"

plan:
	terraform plan -var-file=envs/$(ENV).tfvars -out=tfplan
	@terraform show -json tfplan | jq -r '.resource_changes[] | select(.change.actions | index("delete")) | "DESTROY: \(.address)"'

# Start / stop the single dev node (outside Terraform; node_count is ignored)
dev-up:
	gcloud container clusters resize $$(terraform output -raw cluster_name) \
	  --node-pool $$(terraform output -raw node_pool) --num-nodes 1 \
	  --zone $$(terraform output -raw cluster_zone) --project $$(terraform output -raw project_id) --quiet

dev-down:
	gcloud container clusters resize $$(terraform output -raw cluster_name) \
	  --node-pool $$(terraform output -raw node_pool) --num-nodes 0 \
	  --zone $$(terraform output -raw cluster_zone) --project $$(terraform output -raw project_id) --quiet

.PHONY: init plan dev-up dev-down
