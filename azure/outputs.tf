output "lab" {
  description = "Explicit non-secret metadata. The learner checks live results separately."
  value = {
    mode           = "azure"
    instance       = azurerm_linux_virtual_machine.probe.virtual_machine_id
    hostname       = local.host
    endpoint_ip    = local.ip
    vm_name        = azurerm_linux_virtual_machine.probe.name
    vnet_name      = azurerm_virtual_network.lab.name
    link_present   = length(azurerm_private_dns_zone_virtual_network_link.blob) == 1
    public_access  = azurerm_storage_account.archive.public_network_access_enabled
    resource_group = local.group
    subscription   = var.subscription_id
  }
}
