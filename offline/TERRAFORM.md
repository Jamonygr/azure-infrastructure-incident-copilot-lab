<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.15.8, < 2.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_terraform"></a> [terraform](#provider\_terraform) | n/a |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_incident"></a> [incident](#module\_incident) | ../modules/incident | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [terraform_data.topology](https://registry.terraform.io/providers/hashicorp/terraform/latest/docs/resources/data) | resource |
| [terraform_data.zone_link](https://registry.terraform.io/providers/hashicorp/terraform/latest/docs/resources/data) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_inject_dns_fault"></a> [inject\_dns\_fault](#input\_inject\_dns\_fault) | Set true only for the missing DNS link exercise. | `bool` | `false` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_lab"></a> [lab](#output\_lab) | Safe simulation metadata for the local dashboard. No network checks run here. |
<!-- END_TF_DOCS -->