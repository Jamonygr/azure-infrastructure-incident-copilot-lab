# Teardown and reset

[Workbook](README.md) / Cleanup

Run commands from the repository root. Select the directory you actually applied. If both tracks were used, clean up each separately. Never delete state to make a plan look clean.

## Offline cleanup

```powershell
terraform -chdir=offline plan -destroy
terraform -chdir=offline destroy
terraform -chdir=offline state list
```

Confirm the preview contains only local `terraform_data` objects. After destruction the state listing should be empty. A new Baseline generates a new run ID. The demo has no state or resources.

## Azure cleanup

Use the original lab subscription and the same local variables, public key and state. If the Azure exercise stopped before the baseline, inspect state first. You can destroy the faulty state directly. There is no need to restore the missing link before cleanup.

```powershell
az account show --query "{Name:name,Id:id,Tenant:tenantId}" -o table
$group = Read-Host 'Original dedicated lab resource group'
az resource list --resource-group $group -o table
terraform -chdir=azure state list
terraform -chdir=azure plan -destroy
```

Compare every planned deletion with the original inventory. Stop if anything is outside the lab. Confirm the fresh destroy prompt only after that review.

```powershell
terraform -chdir=azure destroy
terraform -chdir=azure state list
az resource list --resource-group $group --query '[].{Resource:name,Type:type}' -o table
```

Require successful commands and an empty resource listing. Check for detached disks, NICs, private endpoint NICs, DNS zones, the storage account and any remaining private endpoints. Allow time for Azure to finish asynchronous deletion. Review Cost Management after billing data updates.

**If deletion fails**, keep the state and backup secure. Check for locks, policy, permissions and operations in progress. Resolve the specific blocker and review another destroy plan. If state is missing, reconcile the group inventory and recover state before deleting anything. Never bulk-delete an unfamiliar group.

The pre-existing resource group and any model deployment remain under their owners’ control. Clear session settings when finished.

```powershell
Remove-Item Env:TF_VAR_ssh_public_key, Env:AZURE_OPENAI_ENDPOINT, Env:AZURE_OPENAI_DEPLOYMENT -ErrorAction SilentlyContinue
```

Close dashboard tabs. Remove only your generated snapshots and history under `.lab/offline/`, `.lab/demo/` or `.lab/azure/` when they are no longer needed. Protect any remaining plan or state backups. Do not retain real lab results in a public commit.

[Return to the workbook](README.md)
