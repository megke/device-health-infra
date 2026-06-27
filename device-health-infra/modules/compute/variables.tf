variable "environment" {
  description = "Deployment environment (dev / staging / prod)"
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod"
  }
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus"
}

variable "resource_group_name" {
  description = "Resource group to deploy into"
  type        = string
}

variable "subnet_id" {
  description = "ID of the subnet to attach containers to (app subnet from networking module)"
  type        = string
}

variable "container_image" {
  description = "Full container image reference, e.g. ghcr.io/megke/device-health-api:latest"
  type        = string
  default     = "ghcr.io/megke/device-health-api:latest"
}

variable "container_port" {
  description = "Port the container listens on"
  type        = number
  default     = 8080
}

variable "replica_count" {
  description = "Number of container group instances (scale out per environment)"
  type        = number
  default     = 1

  validation {
    condition     = var.replica_count >= 1 && var.replica_count <= 10
    error_message = "replica_count must be between 1 and 10"
  }
}

variable "cpu_cores" {
  description = "vCPU allocation per container"
  type        = number
  default     = 0.5
}

variable "memory_gb" {
  description = "Memory allocation per container in GB"
  type        = number
  default     = 0.5
}

variable "environment_vars" {
  description = "Environment variables injected into the container"
  type        = map(string)
  default = {
    CPU_WARN_THRESHOLD  = "80"
    MEM_WARN_THRESHOLD  = "85"
    DISK_WARN_THRESHOLD = "90"
  }
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID for container diagnostics"
  type        = string
  default     = ""
}

variable "log_analytics_workspace_key" {
  description = "Log Analytics workspace primary key"
  type        = string
  default     = ""
  sensitive   = true
}

variable "tags" {
  description = "Tags applied to all compute resources"
  type        = map(string)
  default     = {}
}
