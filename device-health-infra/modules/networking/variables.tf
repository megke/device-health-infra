variable "environment" {
  description = "Deployment environment (dev / staging / prod)"
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod"
  }
}

variable "location" {
  description = "Azure region for all resources in this module"
  type        = string
  default     = "eastus"
}

variable "resource_group_name" {
  description = "Name of the pre-existing resource group to deploy into"
  type        = string
}

variable "vnet_address_space" {
  description = "CIDR block for the virtual network"
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_config" {
  description = "Map of subnet names to CIDR prefixes"
  type        = map(string)
  default = {
    public  = "10.0.1.0/24"
    private = "10.0.2.0/24"
    app     = "10.0.3.0/24"
  }
}

variable "tags" {
  description = "Tags applied to all resources in this module"
  type        = map(string)
  default     = {}
}
