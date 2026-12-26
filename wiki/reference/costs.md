# Cost and permissions

[Workbook](../README.md) / Cost controls

The offline path uses local compute. It has **no Azure or model charge** unless you opt into a model call. The Azure exercise is billable from provisioning through teardown. Run it in a dedicated resource group and set a cleanup reminder before you start.

## One-hour illustration

Approximate USD retail rates checked on 26 December 2026 using the [Azure Retail Prices API](https://learn.microsoft.com/rest/api/cost-management/retail-prices/azure-retail-prices). The example assumes East US Linux pay-as-you-go, one hour of use, a 32 GiB Standard SSD billing tier and one day of private DNS. This is an illustration, not a quote or a spending limit.

| Component | Assumption | Estimated USD |
| --- | --- | ---: |
| [Linux VM](https://azure.microsoft.com/pricing/details/virtual-machines/linux/) | Standard_B1s × 1 hour | 0.0104 |
| [Private endpoint](https://azure.microsoft.com/pricing/details/private-link/) | Standard private endpoint × 1 hour | 0.0100 |
| [Managed disk](https://azure.microsoft.com/pricing/details/managed-disks/) | E4 LRS at $2.40 monthly divided by 730 hours | 0.0033 |
| [Private DNS zone](https://azure.microsoft.com/pricing/details/dns/) | $0.50 monthly divided by 30 days | 0.0167 |
| **Illustrative subtotal** | **Before transactions, traffic, taxes or AI** | **0.0404** |

Recheck prices in the [Azure pricing calculator](https://azure.microsoft.com/pricing/calculator/) using your region and actual VM and disk sizes. DNS zone charges are prorated daily. Include DNS queries, disk operations, storage usage, private endpoint traffic and any applicable transfer charges. An alternative SKU, extra day or retained disk changes the estimate. Quotas, discounts and free credits vary.

The default topology avoids NAT Gateway, paid Bastion, Firewall, a paid monitoring workspace and a new model deployment. The VM uses one small disk. There is no budget alarm or automatic shutdown. [Deallocation alone](https://learn.microsoft.com/azure/virtual-machines/states-billing) does not remove storage, endpoint or DNS costs.

## Access by task

| Task | Access needed |
| --- | --- |
| Offline exercise | Local file access and installed tools |
| Azure exercise | Scoped resource management and diagnostics access in a disposable group, with providers registered beforehand |
| Optional model | Existing endpoint access and an Entra inference role on that resource. Confirm [input and output rates](https://azure.microsoft.com/pricing/details/azure-openai/) before use. |
| CI | Read access to repository contents, no Azure credentials or model tokens |

[Review the safety notes](../../SECURITY.md) · [Clean up](../teardown.md)
