output "load_balancer_ip" {
  description = "Public IP of the load balancer — hit this to reach device-health-api"
  value       = module.networking.lb_public_ip
}

output "container_private_ips" {
  description = "Private IPs of container group instances"
  value       = module.compute.container_private_ips
}

output "storage_account_name" {
  description = "App storage account name"
  value       = module.storage.storage_account_name
}

output "metrics_endpoint" {
  description = "URL to check device health (once LB IP is assigned)"
  value       = "http://${module.networking.lb_public_ip}/api/v1/status"
}
