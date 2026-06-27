variable "environment" {
  description = "Deployment environment"
  type        = string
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

variable "replication_type" {
  description = "Storage replication type: LRS (dev), ZRS (staging), GRS (prod)"
  type        = string
  default     = "LRS"

  validation {
    condition     = contains(["LRS", "ZRS", "GRS", "RAGRS"], var.replication_type)
    error_message = "replication_type must be one of: LRS, ZRS, GRS, RAGRS"
  }
}

variable "tags" {
  description = "Tags applied to all storage resources"
  type        = map(string)
  default     = {}
}
