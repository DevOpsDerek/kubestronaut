output "resource_group" {
  value = azurerm_resource_group.lab.name
}

output "cluster_name" {
  value = azurerm_kubernetes_cluster.lab.name
}
