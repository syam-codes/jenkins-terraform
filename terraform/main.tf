resource "azurerm_resource_group" "managed" {
  name     = var.resource_group_name
  location = var.location
}
