# Azure Infrastructure Incident Copilot Lab

[![Lab checks](https://github.com/Jamonygr/azure-infrastructure-incident-copilot-lab/actions/workflows/checks.yml/badge.svg)](https://github.com/Jamonygr/azure-infrastructure-incident-copilot-lab/actions/workflows/checks.yml)
[![Terraform](https://img.shields.io/badge/Terraform-1.15.8-6540C2)](https://developer.hashicorp.com/terraform/install)
[![PowerShell](https://img.shields.io/badge/PowerShell-7.2%2B-1864AC)](https://learn.microsoft.com/powershell/scripting/install/installing-powershell)
[![Offline](https://img.shields.io/badge/Offline-Azure%20%240-087868)](wiki/exercises/offline.md)

**An export worker loses private access to Blob Storage. The endpoint still says Approved. What changed?**

Investigate one incident from first alert to verified recovery. Use Terraform to introduce a fault, compare five synthetic records, challenge the copilot’s diagnosis and decide whether to apply its proposed repair.

[Start offline](#secure-quick-start) · [Open the workbook](wiki/README.md) · [Explore the topology](wiki/architecture/overview.md) · [Use Azure](wiki/exercises/azure.md) · [Clean up](wiki/teardown.md)

![A Linux VM reaches Blob Storage via a private endpoint. The fault removes the VNet link to the private DNS zone.](docs/images/architecture-overview.svg)

## What is included

| Track | What you do | What the result proves |
| --- | --- | --- |
| [Offline Terraform](wiki/exercises/offline.md) | Create two local objects, remove one link, review the repair and destroy the simulation. | Real Terraform state transitions with simulated connectivity. No Azure charges. |
| [Azure Terraform](wiki/exercises/azure.md) | Build an isolated VNet, private VM and storage endpoint. Repeat the incident. | Fresh VM observations check DNS and TLS. Azure resources incur charges. |
| [Optional Azure OpenAI](wiki/reference/model.md) | Send the bundled fictional records to an existing deployment. Audit cited findings. | A model can propose a repair. Only the learner can execute it. |

The browser dashboard runs from a local file. Select the red link, inspect a citation or compare the three stages under **Repair & verify**. The first run uses deterministic local rules. No subscription or model key is required.

![Interactive incident dashboard with the missing DNS link, diagnosis, four clickable citations and event timeline](docs/images/dashboard.png)

## Prerequisites

- A recent browser and [PowerShell 7.2 or newer](https://learn.microsoft.com/powershell/scripting/install/installing-powershell). Run the examples in `pwsh`.
- [Terraform 1.15.8](https://developer.hashicorp.com/terraform/install) for both exercises. Git is optional if you download a ZIP.
- Only for Azure, install Azure CLI and review the [permissions, region and cost checks](wiki/exercises/azure.md). Have an SSH **public** key available.
- For development, see the [test matrix](wiki/testing/lab-testing-guide.md). Python, Node and Playwright are test tools, not learner prerequisites.

## Secure quick start

1. Download the lab and preview the fictional incident without calling Terraform.

   ```powershell
   git clone https://github.com/Jamonygr/azure-infrastructure-incident-copilot-lab.git
   Set-Location azure-infrastructure-incident-copilot-lab
   ./Lab.ps1 -Demo -Open
   ```

   On a headless machine, omit `-Open`. Open `.lab/demo/index.html` in a browser. The preview has its own folder and never advances the exercise.

2. Start the **offline** lab from the repository root in a fresh shell. Disable Terraform’s optional version check for the session.

   ```powershell
   $env:CHECKPOINT_DISABLE = '1'
   terraform -chdir=offline init
   terraform -chdir=offline validate
   terraform -chdir=offline plan -var-file=../environments/healthy.tfvars
   ```

3. Expect two local `terraform_data` additions. Review the fresh plan printed by `apply` before typing `yes`.

   ```powershell
   terraform -chdir=offline apply -var-file=../environments/healthy.tfvars
   ./Lab.ps1 -Stage Baseline -Open
   ```

4. Continue with [Exercise 2 · introduce the fault](wiki/exercises/offline.md#2-introduce-the-fault). To stop here, run `terraform -chdir=offline destroy` and verify an empty `terraform -chdir=offline state list`.

## How the investigation works

![Synthetic records feed a cited diagnosis. A learner reviews and applies a one-link repair before checking DNS, TLS, public access and drift.](docs/images/incident-workflow.svg)

The evidence contains a plausible distraction. Compare the time of the security group write with the DNS answers and the scoped inventory. A valid citation proves the record exists. You still need to decide whether it supports the claim.

## Cost and safety

- Start offline. The Azure exercise uses one small VM, a disk, one private endpoint, a DNS zone and a storage account. [See the worked estimate and cost controls](wiki/reference/costs.md).
- Use a dedicated resource group. Keep public storage access disabled, allow no inbound Internet connections and confirm the correct subscription. Never commit credentials, private keys, state, plans or local reports.
- Review every change in the terminal. The dashboard cannot run Terraform. The optional model receives only the shipped synthetic case.
- [Destroy the lab](wiki/teardown.md) and check for resources left behind. Stopping the VM alone leaves charges.

## Automation and documentation

GitHub Actions runs checks without Azure credentials. It can apply only the isolated local simulation. Azure tests use mocked providers and plan mode. Live provisioning and paid inference are separate learner decisions.

| Find | Purpose |
| --- | --- |
| [Wiki home](wiki/README.md) · [Architecture](wiki/architecture/overview.md) | Illustrated exercises, network layout and troubleshooting |
| [Evidence worksheet](wiki/exercises/investigation.md) · [Model setup](wiki/reference/model.md) | Trace claims to raw records, review permissions and reject bad proposals |
| [Offline inputs](offline/TERRAFORM.md) · [Azure inputs](azure/TERRAFORM.md) · [Shared module](modules/incident/TERRAFORM.md) | Generated Terraform references |
| [Testing](wiki/testing/lab-testing-guide.md) · [Security](SECURITY.md) · [Contributing](CONTRIBUTING.md) | Repeatable checks, documented tradeoffs and repository conventions |

This standalone lab complements the [Azure Infrastructure Troubleshooting Lab](https://github.com/Jamonygr/azure-infrastructure-troubleshooting-lab). The [Azure Landing Zone Lab](https://github.com/Jamonygr/azure-landing-zone-lab) inspired its Terraform layout and illustrated documentation. Neither project is required. Use only a subscription you are authorized to manage.
