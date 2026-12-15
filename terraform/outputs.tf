output "resource_group_name" {
  description = "Name of the managed Azure resource group."
  value       = azurerm_resource_group.managed.name
}

output "resource_group_id" {
  description = "ID of the managed Azure resource group."
  value       = azurerm_resource_group.managed.id
}
