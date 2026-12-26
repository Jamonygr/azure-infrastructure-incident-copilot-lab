<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.15.8, < 2.0 |

## Providers

No providers.

## Modules

No modules.

## Resources

No resources.

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_inject_dns_fault"></a> [inject\_dns\_fault](#input\_inject\_dns\_fault) | Remove only the Blob zone link during the fault exercise. | `bool` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_links"></a> [links](#output\_links) | One stable Terraform instance key when linked, no instances during the fault. |
| <a name="output_network"></a> [network](#output\_network) | The address plan and DNS namespace used by both exercises. |
<!-- END_TF_DOCS -->