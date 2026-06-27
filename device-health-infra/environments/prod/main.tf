/*
 * prod environment
 * ─────────────────────────────────────────────────────────────────────────
 * Characteristics:
 *   - 3 container replicas (zone-spread for HA)
 *   - Largest CPU/memory allocation
 *   - GRS storage replication (geo-redundant)
 *   - Zone-redundant public IP (networking module detects prod automatically)
 *   - Log Analytics diagnostics enabled with 90-day retention
 *   - prevent_destroy lifecycle guards on the resource group and storage
 *
 * Deployment requires manual approval — see CI/CD pipeline.
 */

terraform {
  required_version = ">= 1.6.0"

  backend "azurerm" {
    resource_group_name  = "rg-tfstate-prod"
    storage_account_name = "tfstatedevhltprd"
    container_name       = "tfstate"
    key                  = "prod/terraform.tfstate"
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
      # In prod, refuse to delete the resource group if it still contains
      # resources — prevents accidental destruction via terraform destroy.
      prevent_deletion_if_contains_resources = true
    }
    key_vault {
      purge_soft_delete_on_destroy    = false
      recover_soft_deleted_key_vaults = true
    }
  }
}

resource "azurerm_resource_group" "main" {
  name     = "rg-devicehealth-${var.environment}"
  location = var.location
  tags     = local.tags

  # Terraform will error rather than delete this in prod
  lifecycle {
    prevent_destroy = true
  }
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
