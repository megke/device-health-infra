/*
 * staging environment
 * ─────────────────────────────────────────────────────────────────────────
 * Characteristics:
 *   - 2 container replicas (light HA, mirrors prod topology)
 *   - Medium CPU/memory allocation
 *   - ZRS storage replication (zone-resilient)
 *   - Log Analytics diagnostics enabled
 *
 * Remote state: separate storage account from dev (isolation by design)
 */

terraform {
  required_version = ">= 1.6.0"

  backend "azurerm" {
    resource_group_name  = "rg-tfstate-staging"
    storage_account_name = "tfstatedevhltstg"
    container_name       = "tfstate"
    key                  = "staging/terraform.tfstate"
  }

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
  }
}

provider "azurerm" {
  features {}
}

resource "azurerm_resource_group" "main" {
  name     = "rg-devicehealth-${var.environment}"
  location = var.location
  tags     = local.tags
}

locals {
  tags = merge(var.tags, {
    environment = var.environment
    project     = "device-health"
    managed_by  = "terraform"
  })
}

module "networking" {
  source = "../../modules/networking"

  environment         = var.environment
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name
  vnet_address_space  = var.vnet_address_space
  subnet_config       = var.subnet_config
  tags                = local.tags
}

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

module "storage" {
  source = "../../modules/storage"

  environment         = var.environment
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name
  replication_type    = var.storage_replication_type
  tags                = local.tags
}
