.PHONY: help fmt validate plan-dev plan-staging plan-prod apply-dev bootstrap-dev bootstrap-staging bootstrap-prod

ENV ?= dev

help:
	@echo ""
	@echo "  Device Health Infrastructure — Terraform Makefile"
	@echo ""
	@echo "  Bootstrap (run once per environment before terraform init):"
	@echo "    make bootstrap-dev       create remote state storage for dev"
	@echo "    make bootstrap-staging   create remote state storage for staging"
	@echo "    make bootstrap-prod      create remote state storage for prod"
	@echo ""
	@echo "  Day-to-day:"
	@echo "    make fmt                 format all .tf files in place"
	@echo "    make validate            validate all three environments"
	@echo "    make plan  ENV=dev       plan a specific environment"
	@echo "    make apply ENV=dev       apply a specific environment"
	@echo "    make destroy ENV=dev     destroy a specific environment (never run on prod)"
	@echo ""

# ── Bootstrap ─────────────────────────────────────────────────────────────────

bootstrap-dev:
	chmod +x backend/bootstrap.sh && bash backend/bootstrap.sh dev

bootstrap-staging:
	chmod +x backend/bootstrap.sh && bash backend/bootstrap.sh staging

bootstrap-prod:
	chmod +x backend/bootstrap.sh && bash backend/bootstrap.sh prod

# ── Format ────────────────────────────────────────────────────────────────────

fmt:
	terraform fmt -recursive .

fmt-check:
	terraform fmt -check -recursive -diff .

# ── Init (run once per environment after bootstrap) ───────────────────────────

init:
	cd environments/$(ENV) && terraform init

# ── Validate ──────────────────────────────────────────────────────────────────

validate: fmt-check
	@for env in dev staging prod; do \
	  echo "── Validating $$env ──────────────────────────"; \
	  cd environments/$$env && terraform init -backend=false -input=false -no-color > /dev/null && terraform validate && cd ../..; \
	done
	@echo "All environments valid ✓"

# ── Plan / Apply / Destroy ────────────────────────────────────────────────────

plan:
	cd environments/$(ENV) && terraform plan -var-file=terraform.tfvars

apply:
	@if [ "$(ENV)" = "prod" ]; then \
	  read -p "⚠️  Applying to PROD. Type 'yes' to continue: " confirm; \
	  if [ "$$confirm" != "yes" ]; then echo "Aborted."; exit 1; fi; \
	fi
	cd environments/$(ENV) && terraform apply -var-file=terraform.tfvars

destroy:
	@if [ "$(ENV)" = "prod" ]; then \
	  echo "❌  Refusing to destroy prod via Makefile. Use terraform directly if you're certain."; \
	  exit 1; \
	fi
	cd environments/$(ENV) && terraform destroy -var-file=terraform.tfvars

output:
	cd environments/$(ENV) && terraform output
