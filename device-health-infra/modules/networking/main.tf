# ── Virtual Network ─────────────────────────────────────────────────────────
resource "azurerm_virtual_network" "main" {
  name                = "vnet-devicehealth-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = [var.vnet_address_space]
  tags                = var.tags
}

# ── Subnets ──────────────────────────────────────────────────────────────────
# Three-tier layout: public (load balancer), app (containers), private (data)
resource "azurerm_subnet" "subnets" {
  for_each = var.subnet_config

  name                 = "snet-${each.key}-${var.environment}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [each.value]
}

# ── Network Security Group ───────────────────────────────────────────────────
resource "azurerm_network_security_group" "app" {
  name                = "nsg-app-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  # Allow inbound HTTP from the load balancer subnet only
  security_rule {
    name                       = "AllowHTTPFromPublicSubnet"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "8080"
    source_address_prefix      = var.subnet_config["public"]
    destination_address_prefix = var.subnet_config["app"]
  }

  # Allow health probe traffic from Azure Load Balancer
  security_rule {
    name                       = "AllowAzureLoadBalancerProbe"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "8080"
    source_address_prefix      = "AzureLoadBalancer"
    destination_address_prefix = "*"
  }

  # Deny everything else inbound — explicit deny is belt-and-suspenders
  security_rule {
    name                       = "DenyAllInbound"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

# Associate the NSG with the app subnet
resource "azurerm_subnet_network_security_group_association" "app" {
  subnet_id                 = azurerm_subnet.subnets["app"].id
  network_security_group_id = azurerm_network_security_group.app.id
}

# ── Public IP for the Load Balancer ─────────────────────────────────────────
resource "azurerm_public_ip" "lb" {
  name                = "pip-lb-devicehealth-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  # Zone-redundant in prod; zonal in dev/staging to save cost
  zones = var.environment == "prod" ? ["1", "2", "3"] : []
  tags  = var.tags
}

# ── Application Load Balancer ────────────────────────────────────────────────
resource "azurerm_lb" "main" {
  name                = "lb-devicehealth-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "Standard"
  tags                = var.tags

  frontend_ip_configuration {
    name                 = "frontend"
    public_ip_address_id = azurerm_public_ip.lb.id
  }
}

resource "azurerm_lb_backend_address_pool" "main" {
  loadbalancer_id = azurerm_lb.main.id
  name            = "backend-pool"
}

resource "azurerm_lb_probe" "health" {
  loadbalancer_id     = azurerm_lb.main.id
  name                = "device-health-probe"
  protocol            = "Http"
  port                = 8080
  request_path        = "/health"
  interval_in_seconds = 15
  number_of_probes    = 2
}

resource "azurerm_lb_rule" "http" {
  loadbalancer_id                = azurerm_lb.main.id
  name                           = "http"
  protocol                       = "Tcp"
  frontend_port                  = 80
  backend_port                   = 8080
  frontend_ip_configuration_name = "frontend"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.main.id]
  probe_id                       = azurerm_lb_probe.health.id
  disable_outbound_snat          = true
}
