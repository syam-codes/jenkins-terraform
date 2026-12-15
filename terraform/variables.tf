variable "location" {
  description = "Azure region for the resource group."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the Azure resource group managed by this pipeline."
  type        = string
}
