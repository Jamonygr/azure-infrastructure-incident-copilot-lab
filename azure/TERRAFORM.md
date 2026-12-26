<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.15.8, < 2.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | = 4.81.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | 4.81.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_incident"></a> [incident](#module\_incident) | ../modules/incident | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_linux_virtual_machine.probe](https://registry.terraform.io/providers/hashicorp/azurerm/4.81.0/docs/resources/linux_virtual_machine) | resource |
| [azurerm_network_interface.probe](https://registry.terraform.io/providers/hashicorp/azurerm/4.81.0/docs/resources/network_interface) | resource |
| [azurerm_network_interface_security_group_association.workload](https://registry.terraform.io/providers/hashicorp/azurerm/4.81.0/docs/resources/network_interface_security_group_association) | resource |
| [azurerm_network_security_group.probe](https://registry.terraform.io/providers/hashicorp/azurerm/4.81.0/docs/resources/network_security_group) | resource |
| [azurerm_private_dns_zone.blob](https://registry.terraform.io/providers/hashicorp/azurerm/4.81.0/docs/resources/private_dns_zone) | resource |
| [azurerm_private_dns_zone_virtual_network_link.blob](https://registry.terraform.io/providers/hashicorp/azurerm/4.81.0/docs/resources/private_dns_zone_virtual_network_link) | resource |
| [azurerm_private_endpoint.blob](https://registry.terraform.io/providers/hashicorp/azurerm/4.81.0/docs/resources/private_endpoint) | resource |
| [azurerm_storage_account.archive](https://registry.terraform.io/providers/hashicorp/azurerm/4.81.0/docs/resources/storage_account) | resource |
| [azurerm_subnet.endpoints](https://registry.terraform.io/providers/hashicorp/azurerm/4.81.0/docs/resources/subnet) | resource |
| [azurerm_subnet.workload](https://registry.terraform.io/providers/hashicorp/azurerm/4.81.0/docs/resources/subnet) | resource |
| [azurerm_virtual_network.lab](https://registry.terraform.io/providers/hashicorp/azurerm/4.81.0/docs/resources/virtual_network) | resource |
| [azurerm_resource_group.lab](https://registry.terraform.io/providers/hashicorp/azurerm/4.81.0/docs/data-sources/resource_group) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_inject_dns_fault"></a> [inject\_dns\_fault](#input\_inject\_dns\_fault) | Set true only for the missing DNS link exercise. | `bool` | `false` | no |
| <a name="input_lab_id"></a> [lab\_id](#input\_lab\_id) | Unique lowercase suffix for the globally unique ic<suffix> storage account. | `string` | n/a | yes |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Existing, dedicated, empty resource group. Its location sets the lab region. | `string` | n/a | yes |
| <a name="input_ssh_public_key"></a> [ssh\_public\_key](#input\_ssh\_public\_key) | One public RSA key line, 2048 bits or larger. Never provide a private key. | `string` | n/a | yes |
| <a name="input_subscription_id"></a> [subscription\_id](#input\_subscription\_id) | Explicit subscription ID. Verify it against az account show before planning. | `string` | n/a | yes |
| <a name="input_vm_size"></a> [vm\_size](#input\_vm\_size) | Small Ubuntu-compatible SKU. Check capacity, region and price first. | `string` | `"Standard_B1s"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_lab"></a> [lab](#output\_lab) | Explicit non-secret metadata. The learner checks live results separately. |
<!-- END_TF_DOCS -->