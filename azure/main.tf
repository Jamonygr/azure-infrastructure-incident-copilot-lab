module "incident" {
  source           = "../modules/incident"
  inject_dns_fault = var.inject_dns_fault
}

# The group belongs to the learner. Destroy only resources managed by this root.
data "azurerm_resource_group" "lab" {
  name = var.resource_group_name
}

locals {
  group    = data.azurerm_resource_group.lab.name
  location = data.azurerm_resource_group.lab.location
  network  = module.incident.network
  tags     = { lab = "incident-copilot", instance = var.lab_id, lifecycle = "disposable" }
  host     = format("%s.blob.core.windows.net", azurerm_storage_account.archive.name)
  ip       = azurerm_private_endpoint.blob.private_service_connection[0].private_ip_address
}

resource "azurerm_virtual_network" "lab" {
  name                = "vnet-lab"
  address_space       = [local.network.vnet]
  location            = local.location
  resource_group_name = local.group
  tags                = local.tags
}

resource "azurerm_subnet" "workload" {
  name                            = "snet-workload"
  resource_group_name             = local.group
  virtual_network_name            = azurerm_virtual_network.lab.name
  address_prefixes                = [local.network.workload]
  default_outbound_access_enabled = false
}

resource "azurerm_subnet" "endpoints" {
  name                              = "snet-endpoints"
  resource_group_name               = local.group
  virtual_network_name              = azurerm_virtual_network.lab.name
  address_prefixes                  = [local.network.endpoints]
  default_outbound_access_enabled   = false
  private_endpoint_network_policies = "Disabled"
}

resource "azurerm_network_security_group" "probe" {
  name                = "nsg-probe"
  location            = local.location
  resource_group_name = local.group
  tags                = local.tags

  security_rule {
    name                       = "DenyInbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "DenyInternetEgress"
    priority                   = 110
    direction                  = "Outbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "Internet"
  }
}

resource "azurerm_network_interface_security_group_association" "workload" {
  network_interface_id      = azurerm_network_interface.probe.id
  network_security_group_id = azurerm_network_security_group.probe.id
}

resource "azurerm_storage_account" "archive" {
  name                              = "ic${var.lab_id}"
  resource_group_name               = local.group
  location                          = local.location
  account_tier                      = "Standard"
  account_replication_type          = "LRS"
  account_kind                      = "StorageV2"
  min_tls_version                   = "TLS1_2"
  https_traffic_only_enabled        = true
  public_network_access_enabled     = false
  allow_nested_items_to_be_public   = false
  shared_access_key_enabled         = false
  infrastructure_encryption_enabled = true
  default_to_oauth_authentication   = true
  tags                              = local.tags

  network_rules {
    default_action = "Deny"
    bypass         = ["None"]
  }
}

resource "azurerm_private_dns_zone" "blob" {
  name                = local.network.zone
  resource_group_name = local.group
  tags                = local.tags
}

# The only resource toggled by inject_dns_fault.
resource "azurerm_private_dns_zone_virtual_network_link" "blob" {
  for_each              = module.incident.links
  name                  = "link-blob"
  resource_group_name   = local.group
  private_dns_zone_name = azurerm_private_dns_zone.blob.name
  virtual_network_id    = azurerm_virtual_network.lab.id
  registration_enabled  = false
  tags                  = local.tags
}

resource "azurerm_private_endpoint" "blob" {
  name                = "pe-blob"
  location            = local.location
  resource_group_name = local.group
  subnet_id           = azurerm_subnet.endpoints.id
  tags                = local.tags

  private_service_connection {
    name                           = "archive-blob"
    private_connection_resource_id = azurerm_storage_account.archive.id
    subresource_names              = [local.network.endpoint_type]
    is_manual_connection           = false
  }
  private_dns_zone_group {
    name                 = "archive"
    private_dns_zone_ids = [azurerm_private_dns_zone.blob.id]
  }
}

resource "azurerm_network_interface" "probe" {
  name                = "nic-probe"
  location            = local.location
  resource_group_name = local.group
  tags                = local.tags
  ip_configuration {
    name                          = "private"
    subnet_id                     = azurerm_subnet.workload.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_linux_virtual_machine" "probe" {
  depends_on                      = [azurerm_network_interface_security_group_association.workload]
  name                            = "vm-probe"
  resource_group_name             = local.group
  location                        = local.location
  size                            = var.vm_size
  admin_username                  = "labuser"
  network_interface_ids           = [azurerm_network_interface.probe.id]
  disable_password_authentication = true
  tags                            = local.tags
  admin_ssh_key {
    username   = "labuser"
    public_key = trimspace(var.ssh_public_key)
  }
  os_disk {
    name                 = "os-probe"
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
  }
  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
  boot_diagnostics {}
  # No package installation, VM extension, Internet download or inbound shell.
  custom_data = base64encode(join("\n", ["#cloud-config", yamlencode({
    write_files = [
      {
        path        = "/usr/local/bin/lab-probe"
        permissions = "0755"
        content     = file("${path.module}/probe.py")
      },
      {
        path    = "/etc/systemd/system/lab-probe.service"
        content = <<-UNIT
          [Unit]
          Description=Incident lab private path probe
          After=network-online.target
          [Service]
          ExecStart=/usr/local/bin/lab-probe ${local.host} ${local.ip}
          Restart=always
          RestartSec=30
          StandardOutput=tty
          TTYPath=/dev/ttyS0
          NoNewPrivileges=yes
          [Install]
          WantedBy=multi-user.target
        UNIT
      }
    ]
    runcmd = [["systemctl", "daemon-reload"], ["systemctl", "enable", "--now", "lab-probe.service"]]
  })]))
}
