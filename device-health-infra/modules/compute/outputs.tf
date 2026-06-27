output "container_group_ids" {
  description = "List of container group resource IDs"
  value       = [for cg in azurerm_container_group.app : cg.id]
}

output "container_private_ips" {
  description = "Private IP addresses of all container group instances"
  value       = [for cg in azurerm_container_group.app : cg.ip_address]
}

output "replica_count" {
  description = "Number of running container group replicas"
  value       = var.replica_count
}
