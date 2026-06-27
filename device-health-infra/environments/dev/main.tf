/*
 * dev environment
 * ─────────────────────────────────────────────────────────────────────────
 * Characteristics:
 *   - 1 container replica  (no HA needed)
 *   - Smallest CPU/memory allocation
 *   - LRS storage replication (cheapest)
 *   - No Log Analytics diagnostics (cost saving)
 *   - Zone-redundancy OFF on the public IP
 *
 * Remote state: Azure Blob Storage (created by backend/bootstrap.sh)
 * Run:  cd environments/dev && terraform init && terraform apply
 */

terraform {
  required_version = ">= 1.6.0"

  backend "azurerm" {
    resource_group_name  = "rg-tfstate-dev"
    storage_account_name = "tfstatedevhltdev"
    container_name       = "tfstate"
    key                  = "dev/terraform.tfstate"
  }

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false  # allow easy teardown in dev
    }
  }
}

# ── Resource Group ────────────────────────────────────────────────────────────
resource "azurerm_resource_group" "main" {
  name     = "rg-devicehealth-${var.environment}"
  location = var.location
  tags     = local.tags
}

# ── Shared locals ─────────────────────────────────────────────────────────────
locals {
  tags = merge(var.tags, {
    environment = var.environment
    project     = "device-health"
    managed_by  = "terraform"
  })
}

# ── Networking module ─────────────────────────────────────────────────────────
module "networking" {
  source = "../../modules/networking"

  environment         = var.environment
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name
  vnet_address_space  = var.vnet_address_space
  subnet_config       = var.subnet_config
  tags                = local.tags
}

# ── Compute module ────────────────────────────────────────────────────────────
module "compute" {
  source = "../../modules/compute"

  environment         = var.environment
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name
  subnet_id           = module.networking.app_subnet_id
  container_image     = var.container_image
  replica_count       = var.replica_count
  cpu_cores           = var.cpu_cores
  memory_gb           = var.memory_gb
  environment_vars    = var.container_env_vars
  tags                = local.tags

  depends_on = [module.networking]
}

# ── Storage module ────────────────────────────────────────────────────────────
module "storage" {
  source = "../../modules/storage"

  environment         = var.environment
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name
  replication_type    = var.storage_replication_type
  tags                = local.tags
}
