variable "environment" {
  description = "Deployment environment identifier"
  type        = string
  default     = "dev"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus"
}

variable "vnet_address_space" {
  type    = string
  default = "10.0.0.0/16"
}

variable "subnet_config" {
  type = map(string)
  default = {
    public  = "10.0.1.0/24"
    private = "10.0.2.0/24"
    app     = "10.0.3.0/24"
  }
}

variable "container_image" {
  description = "device-health-api container image"
  type        = string
  default     = "ghcr.io/megke/device-health-api:latest"
}

variable "replica_count" {
  description = "Number of container replicas"
  type        = number
  default     = 1
}

variable "cpu_cores" {
  type    = number
  default = 0.5
}

variable "memory_gb" {
  type    = number
  default = 0.5
}

variable "container_env_vars" {
  type = map(string)
  default = {
    CPU_WARN_THRESHOLD  = "80"
    MEM_WARN_THRESHOLD  = "85"
    DISK_WARN_THRESHOLD = "90"
  }
}

variable "storage_replication_type" {
  type    = string
  default = "LRS"
}

variable "tags" {
  type    = map(string)
  default = {}
}
