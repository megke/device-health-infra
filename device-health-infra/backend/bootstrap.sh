#!/usr/bin/env bash
# bootstrap.sh
# ─────────────────────────────────────────────────────────────────────────────
# Run ONCE before any `terraform init` to create the Azure Storage Account
# that holds remote Terraform state. This is the classic chicken-and-egg
# problem: you can't use Terraform to create the bucket that stores Terraform
# state, so we use the Azure CLI instead.
#
# Usage:
#   az login                          # authenticate first
#   chmod +x backend/bootstrap.sh
#   ./backend/bootstrap.sh [dev|staging|prod]
#
# After this runs, `terraform init` in any environment directory will succeed.
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

ENV=${1:-dev}

# ── Configurable names ──────────────────────────────────────────────────────
RESOURCE_GROUP="rg-tfstate-${ENV}"
LOCATION="eastus"
# Storage account names: 3-24 chars, lowercase alphanumeric only
STORAGE_ACCOUNT="tfstatedevhlt${ENV}"     # device-health-terraform
CONTAINER_NAME="tfstate"
# ───────────────────────────────────────────────────────────────────────────

echo "── Bootstrapping Terraform remote state for environment: ${ENV} ──"

echo "1/4  Creating resource group: ${RESOURCE_GROUP}"
az group create \
  --name     "${RESOURCE_GROUP}" \
  --location "${LOCATION}" \
  --output   none

echo "2/4  Creating storage account: ${STORAGE_ACCOUNT}"
az storage account create \
  --name                "${STORAGE_ACCOUNT}" \
  --resource-group      "${RESOURCE_GROUP}" \
  --location            "${LOCATION}" \
  --sku                 Standard_LRS \
  --kind                StorageV2 \
  --min-tls-version     TLS1_2 \
  --allow-blob-public-access false \
  --output              none

echo "3/4  Enabling versioning (protects state from accidental deletion)"
az storage account blob-service-properties update \
  --account-name        "${STORAGE_ACCOUNT}" \
  --resource-group      "${RESOURCE_GROUP}" \
  --enable-versioning   true \
  --output              none

echo "4/4  Creating blob container: ${CONTAINER_NAME}"
az storage container create \
  --name           "${CONTAINER_NAME}" \
  --account-name   "${STORAGE_ACCOUNT}" \
  --auth-mode      login \
  --output         none

echo ""
echo "✓ Done. Add this backend block to environments/${ENV}/main.tf:"
echo ""
echo '  terraform {'
echo '    backend "azurerm" {'
echo "      resource_group_name  = \"${RESOURCE_GROUP}\""
echo "      storage_account_name = \"${STORAGE_ACCOUNT}\""
echo "      container_name       = \"${CONTAINER_NAME}\""
echo "      key                  = \"${ENV}/terraform.tfstate\""
echo '    }'
echo '  }'
echo ""
echo "Then run:  cd environments/${ENV} && terraform init"
