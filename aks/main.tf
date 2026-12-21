locals {
  tags = {
    project    = var.name
    managed-by = "terraform"
  }
}

resource "azurerm_resource_group" "lab" {
  name     = "rg-${var.name}"
  location = var.location
  tags     = local.tags
}

resource "azurerm_kubernetes_cluster" "lab" {
  name                = var.name
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  node_resource_group = "rg-${var.name}-nodes"
  dns_prefix          = var.name
  kubernetes_version  = var.kubernetes_version
  sku_tier            = "Free"
  tags                = local.tags

  default_node_pool {
    name            = "system"
    node_count      = var.node_count
    vm_size         = var.vm_size
    os_disk_size_gb = 64
  }

  identity {
    type = "SystemAssigned"
  }

  # Bring-your-own CNI: ./lab installs the same open-source Cilium as the local
  # cluster. Nodes stay NotReady until that happens.
  network_profile {
    network_plugin    = "none"
    load_balancer_sku = "standard"
    service_cidr      = "10.0.0.0/16"
    dns_service_ip    = "10.0.0.10"
  }

  # Manual: a fixed node count keeps the cost predictable (no Karpenter-style autoprovisioning).
  node_provisioning_profile {
    mode = "Manual"
  }

  dynamic "api_server_access_profile" {
    for_each = length(var.api_authorized_ip_ranges) > 0 ? [1] : []
    content {
      authorized_ip_ranges = var.api_authorized_ip_ranges
    }
  }
}

resource "time_static" "budget_start" {
  count = var.budget_email == "" ? 0 : 1
}

resource "azurerm_consumption_budget_resource_group" "lab" {
  count             = var.budget_email == "" ? 0 : 1
  name              = "${var.name}-monthly"
  resource_group_id = azurerm_resource_group.lab.id
  amount            = var.budget_amount
  time_grain        = "Monthly"

  time_period {
    start_date = formatdate("YYYY-MM-01'T'00:00:00Z", time_static.budget_start[0].rfc3339)
  }

  dynamic "notification" {
    for_each = [50, 90]
    content {
      operator       = "GreaterThan"
      threshold      = notification.value
      contact_emails = [var.budget_email]
    }
  }
}
