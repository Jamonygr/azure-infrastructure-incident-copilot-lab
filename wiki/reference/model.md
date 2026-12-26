# Optional Azure OpenAI analysis

[Workbook](../README.md) / Model setup

Default runs use [deterministic PowerShell rules](../../scripts/Incident.ps1). They correlate the probe transition, successful link deletion, endpoint status and scoped link count. The dashboard identifies the engine that supplied the diagnosis.

For a real AI comparison, use an **existing Azure OpenAI deployment** authorized to receive the synthetic case. This lab creates no model resource. A call may incur charges even if the answer is withheld.

![Synthetic records, advisory copilot, human review and Terraform repair](../../docs/images/incident-workflow.svg)

## Access and setup

- Use an Azure public cloud endpoint in the form `https://RESOURCE.openai.azure.com`. The script rejects custom hosts, API paths and redirects.
- Select a chat deployment that supports [Azure OpenAI v1 chat completions](https://learn.microsoft.com/azure/ai-foundry/openai/api-version-lifecycle?view=foundry-classic), JSON object responses and `max_completion_tokens`. Use the deployment name assigned by its owner.
- Sign in with Azure CLI. Request [Cognitive Services OpenAI User](https://learn.microsoft.com/azure/foundry-classic/openai/how-to/role-based-access-control#cognitive-services-openai-user) on the existing resource or equivalent inference access. This is separate from Terraform permissions. The identity running the model comparison need not have write access to any lab resource.
- Check [model-specific token rates](https://azure.microsoft.com/pricing/details/azure-openai/), region, quotas, your organization’s data rules and network access. The client requests at most 600 completion tokens in one request. No automatic retries. An existing provisioned deployment may have separate charges.

After recording Baseline and applying the fault, run the Incident stage once without the model. Save your hypothesis, then compare.

```powershell
az login
az account show -o table
$env:AZURE_OPENAI_ENDPOINT = Read-Host 'Existing Azure OpenAI resource endpoint'
$env:AZURE_OPENAI_DEPLOYMENT = Read-Host 'Chat deployment name'
./Lab.ps1 -Mode Offline -Stage Incident -UseModel -Open
```

Here `Offline` selects local Terraform state. **Adding `-UseModel` makes a network request.** For the Azure exercise use `-Mode Azure` while signed into the matching lab subscription. If you have separate accounts, use the local track for the model comparison.

## What crosses the boundary

Only the system instruction and the hash-checked [fictional records](../../evidence/INC-042.json) are sent as messages. The client requests an Entra token in memory for `https://ai.azure.com/.default`. It never needs a committed API key. Keep debug logs, Terraform state, plan files, screenshots of real environments, tokens and real logs out of the model input.

The model selects a hypothesis and constrained action, cites supporting record IDs and explains uncertainty. The local checker verifies the event chain and required citation set independently. It can withhold the repair on conflicts, unknown IDs, an invalid proposal or missing evidence. Treat free text as untrusted. A valid ID cannot guarantee a correct explanation.

The dashboard displays model text as inert text. It derives the repair preview from a fixed action and the selected track. No generated shell commands run. Only the learner can change the Terraform configuration and approve an interactive apply.

## Failure and cleanup

If sign-in fails, the model lacks JSON support, the endpoint is unreachable or the service throttles a call, inspect the settings and quota. A failed request may leave an older snapshot on disk. Check the engine and timestamp. Run the same command **without** `-UseModel` for the local explanation. No model is necessary to finish.

```powershell
Remove-Item Env:AZURE_OPENAI_ENDPOINT, Env:AZURE_OPENAI_DEPLOYMENT -ErrorAction SilentlyContinue
```

This clears session configuration. It does not remove a shared deployment. [Return to the investigation](../exercises/investigation.md).
