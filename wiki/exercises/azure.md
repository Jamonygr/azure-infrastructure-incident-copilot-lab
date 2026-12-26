# Optional Azure exercise

[Workbook](../README.md) / Azure Terraform

**This track creates billable resources.** Complete the [offline exercise](offline.md) first. Use an authorized sandbox and an existing empty resource group that you can manage. The resources are disposable. No Azure run was performed to publish this lab.

![Private VM and separate endpoint subnet with a removable DNS zone link](../../docs/images/architecture-overview.svg)

## 1. Check scope, credentials and cost

Use PowerShell 7.2+, Azure CLI, Terraform 1.15.8, a browser and an OpenSSH RSA **public** key of 2048 bits or more. Run all examples from the repository root in a clean shell. Never paste the private key. The key satisfies VM provisioning requirements. There is no inbound SSH rule.

Use [Contributor](https://learn.microsoft.com/azure/role-based-access-control/built-in-roles/privileged#contributor) on the dedicated group or equivalent scoped permissions to read, create and delete the network, storage and compute resources and read boot diagnostics. Ask the subscription administrator to pre-register `Microsoft.Network`, `Microsoft.Storage` and `Microsoft.Compute` if needed. No Owner role, role assignments or storage data access are required. Provider registration is disabled in this root.

```powershell
az login
az account list --query "[].{Name:name,Id:id,Tenant:tenantId}" -o table
$sub = Read-Host 'Approved subscription ID'
$group = Read-Host 'Existing empty lab group'
az account set --subscription $sub
az account show --query "{Name:name,Id:id,Tenant:tenantId}" -o table
az group show --name $group --query "{Name:name,Region:location}" -o table
az resource list --resource-group $group -o table
$region = az group show --name $group --query location -o tsv
az vm list-skus --location $region --size Standard_B1s --all -o table
az vm list-usage --location $region -o table
```

Stop on a failed check, a subscription mismatch, a nonempty group or insufficient quota. Check [regional pricing](../reference/costs.md) and SKU restrictions. If B1s is unavailable, choose a supported low-cost x64 size in `azure/terraform.tfvars` and reprice it before continuing. Review any policy requirements for regions, tags or storage accounts.

```powershell
Copy-Item ./azure/terraform.tfvars.example ./azure/terraform.tfvars -Confirm
$env:TF_VAR_ssh_public_key = (Get-Content -Raw -LiteralPath "$HOME/.ssh/id_rsa.pub").Trim()
```

Use your own public key path. If `azure/terraform.tfvars` already exists, preserve it and edit it directly. Set `subscription_id` to the verified ID, `resource_group_name` to the group and `lab_id` to 6–16 lowercase letters and digits. Storage uses `ic` followed by that suffix, globally unique. Check the name with `az storage account check-name --name icYOURSUFFIX` after replacing the example. Exclude local variables, state and plans from source control. See [state safety](../../SECURITY.md).

## 2. Establish the baseline

```powershell
terraform -chdir=azure init -lockfile=readonly
terraform -chdir=azure validate
terraform -chdir=azure plan -var-file=../environments/healthy.tfvars
```

Review every addition. Expect one VNet, two subnets, a network security group and association, one NIC and Linux VM with its OS disk, one storage account, one private endpoint with a zone group, a private DNS zone and its VNet link. The existing group is read only. Stop for unexpected replacements, public IPs, gateways or role grants.

```powershell
terraform -chdir=azure apply -var-file=../environments/healthy.tfvars
terraform -chdir=azure output -json lab
./Lab.ps1 -Mode Azure -Stage Baseline -Open
```

Confirm the fresh plan manually. Keep the **exact endpoint IP** from your lab. Do not assume it equals the example address. The script checks subscription, endpoint approval and disabled public storage access. It waits for a new VM result after invocation. Expect TLS passed and a matching address. If bootstrapping is slow, wait and rerun the last command. A timeout is unverified. Do not break the lab until the baseline passes.

## 3. Introduce the fault

```powershell
terraform -chdir=azure plan -var-file=../environments/fault.tfvars
terraform -chdir=azure apply -var-file=../environments/fault.tfvars
./Lab.ps1 -Mode Azure -Stage Incident -Open
```

Review **0 to add, 0 to change, 1 to destroy**. The only deletion must be `azurerm_private_dns_zone_virtual_network_link.blob["blob"]`. Abort any other change. A stale DNS cache can briefly return the old answer. The probe should eventually see another IP or no IPv4 answer and skip TLS. Private endpoint approval and the private A record should persist.

Use the [incident worksheet](investigation.md) to analyze the fictional case. Check the live link independently. A real inventory read takes precedence over the case.

```powershell
$zone = 'privatelink.blob.core.windows.net'
az network private-dns link vnet list -g $group -z $zone -o table
az network private-dns record-set a list -g $group -z $zone -o table
az network private-endpoint show -g $group -n pe-blob --query 'privateLinkServiceConnections[0].privateLinkServiceConnectionState.status' -o tsv
```

Look for no matching link, an A record with your private address and `Approved`. If a check disagrees, pause and inspect the [diagnostic guide](../testing/lab-testing-guide.md). Keep storage closed.

## 4. Repair and verify

```powershell
terraform -chdir=azure plan -var-file=../environments/healthy.tfvars
terraform -chdir=azure apply -var-file=../environments/healthy.tfvars
```

Confirm **1 to add, 0 to change, 0 to destroy**, restoring only `link-blob`. Type `no` to reject or `yes` to approve the current plan. A rejection leaves the fault active. The dashboard never applies it.

```powershell
./Lab.ps1 -Mode Azure -Stage Recovery -Open
az network private-dns link vnet list -g $group -z $zone -o table
terraform -chdir=azure plan -var-file=../environments/healthy.tfvars -detailed-exitcode
$LASTEXITCODE
```

Require a fresh VM observation, the exact baseline IP, verified TLS on the original hostname, disabled public access, the restored VNet link and plan exit `0`. These checks do not prove application data permissions. Finish with [Azure teardown](../teardown.md#azure-cleanup), even after a partial or failed run.
