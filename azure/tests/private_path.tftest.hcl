# These tests must never use real providers or apply.
mock_provider "azurerm" {
  mock_data "azurerm_resource_group" {
    defaults = {
      location = "eastus"
    }
  }
}

variables {
  subscription_id     = "00000000-0000-0000-0000-000000000000"
  resource_group_name = "rg-incident-test"
  lab_id              = "mockonly123"
  ssh_public_key      = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDIV50390Hze4/bt5MOqBrYeqMfe1bUw3ZgTR3En2DiwLZmY6ui1JWOS+23vxd2TPdSMHh7gMrIcwXHVSo7D1EwZk+cH1Zy1lbn2jcdfck5YVqJD1WubAajGbuClWexmbFi3fYizJhLF8TMjNTJWcGq0avLdoD2b9ADJg+04X5moyt4MeCavIN7eHj2xAdJ5jqU5qfcTpv/fHUjnYt5HfXQ9hM9EhwtaUTDkQocUZki7SIQuYQtSIXbqb6V52ume6upbvO4ujccgKM5NF8cmc4SVfFRnOx8XHfvIlGppqWHkZdHNL7covFadIIb9lXzfcbd1SXeAa66qER1Gd5wmB4P mock"
}

run "baseline" {
  command = plan
  assert {
    condition     = output.lab.link_present && !azurerm_private_dns_zone_virtual_network_link.blob["blob"].registration_enabled
    error_message = "The baseline must resolve the private zone without VM registration."
  }
  assert {
    condition     = azurerm_private_dns_zone.blob.name == "privatelink.blob.core.windows.net" && azurerm_private_endpoint.blob.private_service_connection[0].subresource_names[0] == "blob"
    error_message = "The zone and private endpoint must target Blob."
  }
  assert {
    condition     = !azurerm_subnet.workload.default_outbound_access_enabled && azurerm_linux_virtual_machine.probe.disable_password_authentication && azurerm_network_interface.probe.ip_configuration[0].public_ip_address_id == null
    error_message = "Keep the VM private, with no passwords or default Internet egress."
  }
}

run "isolated_fault" {
  command = plan
  variables { inject_dns_fault = true }
  assert {
    condition     = !output.lab.link_present && length(azurerm_private_dns_zone_virtual_network_link.blob) == 0
    error_message = "The VNet link must be absent."
  }
  assert {
    condition     = azurerm_private_endpoint.blob.name == "pe-blob" && azurerm_private_endpoint.blob.private_dns_zone_group[0].name == "archive" && azurerm_linux_virtual_machine.probe.name == "vm-probe" && azurerm_private_dns_zone.blob.name == "privatelink.blob.core.windows.net"
    error_message = "The zone group, private endpoint, zone and VM must remain."
  }
  assert {
    condition     = !output.lab.public_access && !azurerm_storage_account.archive.allow_nested_items_to_be_public && !azurerm_storage_account.archive.shared_access_key_enabled && azurerm_storage_account.archive.https_traffic_only_enabled
    error_message = "The exercise must never open the public endpoint or enable shared keys."
  }
}

run "recovery" {
  command = plan
  variables { inject_dns_fault = false }
  assert {
    condition     = length(azurerm_private_dns_zone_virtual_network_link.blob) == 1 && azurerm_private_dns_zone_virtual_network_link.blob["blob"].name == "link-blob" && !output.lab.public_access
    error_message = "Recreate the same private DNS link and keep public access disabled."
  }
  assert {
    condition     = anytrue([for rule in azurerm_network_security_group.probe.security_rule : rule.direction == "Inbound" && rule.access == "Deny" && rule.source_address_prefix == "*" && rule.priority == 100])
    error_message = "The VM must retain the deny rule."
  }
}

run "reject_bad_name" {
  command = plan
  variables { lab_id = "Bad-name!" }
  expect_failures = [var.lab_id]
}
