module "incident" {
  source           = "../modules/incident"
  inject_dns_fault = var.inject_dns_fault
}

# The topology persists across the incident. There is no network provider.
resource "terraform_data" "topology" {
  input = {
    network       = module.incident.network
    endpoint_ip   = cidrhost(module.incident.network.endpoints, 4)
    hostname      = "icarchive42.blob.core.windows.net"
    public_access = false
    vm_name       = "vm-probe"
    vnet_name     = "vnet-lab"
  }
}

resource "terraform_data" "zone_link" {
  for_each = module.incident.links
  input = {
    zone = terraform_data.topology.input.network.zone
    vnet = terraform_data.topology.input.vnet_name
  }
}
