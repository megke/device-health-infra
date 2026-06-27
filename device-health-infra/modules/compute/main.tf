# ── Container Groups ─────────────────────────────────────────────────────────
# One container group per replica. ACI doesn't support horizontal scaling
# within a single group, so we use count to create N independent groups
# that all sit behind the same load balancer backend pool.
#
# In production you would typically use Azure Kubernetes Service for this,
# but ACI is the right choice here: it's simpler to provision with Terraform,
# has no control-plane cost, and the device-health-api is a single-container
# stateless service that doesn't need inter-pod communication.

resource "azurerm_container_group" "app" {
  count = var.replica_count

  # Append index so each replica has a unique, predictable name
  name                = "aci-devicehealth-${var.environment}-${count.index}"
  location            = var.location
  resource_group_name = var.resource_group_name
  ip_address_type     = "Private"      # stays inside the VNet — LB is the public face
  subnet_ids          = [var.subnet_id]
  os_type             = "Linux"
  restart_policy      = "Always"
  tags                = var.tags

  container {
    name   = "device-health-api"
    image  = var.container_image
    cpu    = var.cpu_cores
    memory = var.memory_gb

    ports {
      port     = var.container_port
      protocol = "TCP"
    }

    # Threshold config injected as env vars — mirrors the ConfigMap pattern
    # used in the Kubernetes project so the same image works in both runtimes.
    dynamic "environment_variables" {
      for_each = var.environment_vars
      content {
        name  = environment_variables.key
        value = environment_variables.value
      }
    }

    # Liveness probe — ACI restarts the container if /health stops responding
    liveness_probe {
      http_get {
        path   = "/health"
        port   = var.container_port
        scheme = "Http"
      }
      initial_delay_seconds = 10
      period_seconds        = 15
      failure_threshold     = 3
      success_threshold     = 1
      timeout_seconds       = 3
    }

    # Readiness probe — ACI only routes traffic once /health returns 200
    readiness_probe {
      http_get {
        path   = "/health"
        port   = var.container_port
        scheme = "Http"
      }
      initial_delay_seconds = 5
      period_seconds        = 10
      failure_threshold     = 3
      success_threshold     = 1
      timeout_seconds       = 3
    }
  }

  # Ship container stdout/stderr to Log Analytics when workspace credentials
  # are provided (enabled in staging and prod, skipped in dev to save cost).
  dynamic "diagnostics" {
    for_each = var.log_analytics_workspace_id != "" ? [1] : []
    content {
      log_analytics {
        workspace_id  = var.log_analytics_workspace_id
        workspace_key = var.log_analytics_workspace_key
      }
    }
  }
}

# ── Log Analytics Workspace ───────────────────────────────────────────────────
# Created only when no external workspace ID is provided (dev skips this).
resource "azurerm_log_analytics_workspace" "main" {
  count = var.log_analytics_workspace_id == "" ? 0 : 0  # caller supplies workspace

  name                = "law-devicehealth-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = var.environment == "prod" ? 90 : 30
  tags                = var.tags
}
