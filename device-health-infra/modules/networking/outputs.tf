output "vnet_id" {
  description = "ID of the virtual network"
  value       = azurerm_virtual_network.main.id
}

output "vnet_name" {
  description = "Name of the virtual network"
  value       = azurerm_virtual_network.main.name
}

output "subnet_ids" {
  description = "Map of subnet name → subnet ID"
  value       = { for k, v in azurerm_subnet.subnets : k => v.id }
}

output "app_subnet_id" {
  description = "ID of the app subnet (where containers run)"
  value       = azurerm_subnet.subnets["app"].id
}

output "lb_backend_pool_id" {
  description = "ID of the load balancer backend address pool"
  value       = azurerm_lb_backend_address_pool.main.id
}

output "lb_public_ip" {
  description = "Public IP address of the load balancer"
  value       = azurerm_public_ip.lb.ip_address
}

output "nsg_app_id" {
  description = "ID of the app-tier network security group"
  value       = azurerm_network_security_group.app.id
}
