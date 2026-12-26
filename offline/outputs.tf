output "lab" {
  description = "Safe simulation metadata for the local dashboard. No network checks run here."
  value = {
    mode           = "offline"
    instance       = terraform_data.topology.id
    hostname       = terraform_data.topology.input.hostname
    endpoint_ip    = terraform_data.topology.input.endpoint_ip
    vm_name        = terraform_data.topology.input.vm_name
    vnet_name      = terraform_data.topology.input.vnet_name
    public_access  = terraform_data.topology.input.public_access
    link_present   = length(terraform_data.zone_link) == 1
    resource_group = "rg-synthetic"
  }
}
