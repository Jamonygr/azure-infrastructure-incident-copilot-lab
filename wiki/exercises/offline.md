# Offline exercise

[Workbook](../README.md) / Offline Terraform

Practice the full incident without Azure sign-in or model calls. The Terraform resources and approval prompts are real. DNS responses and TLS checks are simulated from the applied link state. Use PowerShell 7.2+, Terraform 1.15.8 and a browser. Run every block from the repository root.

![The synthetic case in the local dashboard](../../docs/images/dashboard.png)

## 1. Establish a baseline

Use a fresh shell with no `TF_CLI_ARGS*`, `TF_DATA_DIR`, `TF_WORKSPACE` or `TF_VAR_*` overrides. Keep the two roots in separate directories. To disconnect entirely, download Terraform and the repository first.

```powershell
$env:CHECKPOINT_DISABLE = '1'
terraform -chdir=offline init
terraform -chdir=offline validate
terraform -chdir=offline plan -var-file=../environments/healthy.tfvars
terraform -chdir=offline apply -var-file=../environments/healthy.tfvars
./Lab.ps1 -Stage Baseline -Open
```

Inspect each plan. On the first run, expect **2 to add**. Type `yes` only after confirming the resources are `terraform_data.topology` and `terraform_data.zone_link["blob"]`. The dashboard reports `10.20.2.4` and TLS passed. Repeating Baseline starts a new journal.

## 2. Introduce the fault

```powershell
terraform -chdir=offline plan -var-file=../environments/fault.tfvars
terraform -chdir=offline apply -var-file=../environments/fault.tfvars
./Lab.ps1 -Stage Incident -Open
```

Confirm the single link deletion. The simulated probe now receives `192.0.2.20`, a documentation address that stands in for a public answer. TLS is skipped. The topology object and endpoint stay in place.

## 3. Investigate

Open **Evidence** and filter to Activity Log. Which operation actually explains the change of IP? Write down the resource and time. Then inspect the Resource Graph scope, matching link count and connection status. Use the [worksheet](investigation.md) before viewing the proposed repair.

The local analyzer cites the evidence. To compare it with a real model, follow [optional model setup](../reference/model.md). The model path requires network access and may incur charges.

## 4. Reject then approve

```powershell
terraform -chdir=offline plan -var-file=../environments/healthy.tfvars
terraform -chdir=offline apply -var-file=../environments/healthy.tfvars
```

First type `no`. Terraform reports a cancelled apply. Inspect `terraform -chdir=offline output -json lab` and confirm `link_present` remains false. If the change is anything except one addition, stop and inspect your working directory and variables.

```powershell
terraform -chdir=offline apply -var-file=../environments/healthy.tfvars
```

Review the fresh plan and type `yes` when satisfied. A saved plan passed to `apply` does not ask again, so this lab uses [interactive apply](https://developer.hashicorp.com/terraform/cli/commands/apply) with no saved plan.

## 5. Verify and reset

```powershell
./Lab.ps1 -Stage Recovery -Open
terraform -chdir=offline plan -detailed-exitcode -var-file=../environments/healthy.tfvars
$LASTEXITCODE
```

In **Repair & verify**, compare all three observations. Expect the original private IP, TLS passed, public access disabled and a final plan exit code of `0`. Exit `2` means changes remain. Exit `1` means the plan failed. A stale page may need a refresh. The run ID and revision identify the generated snapshot.

Run [teardown](../teardown.md) or repeat from Baseline. The journal and generated page stay local under `.lab/offline/`. The demo uses a separate directory.
