# Incident Copilot workbook

**Your assignment** is to restore a private path without exposing a storage account. Record what you saw, what you changed and what proved recovery. The dashboard and the terminal tell different parts of the story.

![Incident workflow from telemetry through learner approval and verification](../docs/images/incident-workflow.svg)

## Choose a path

| Step | Goal | Open |
| --- | --- | --- |
| 1 | Trace the VM’s DNS lookup and HTTPS connection. | [Architecture and subnet map](architecture/overview.md) |
| 2 | Choose one track. Record a healthy baseline, then introduce the fault. | [Offline](exercises/offline.md) or [Azure](exercises/azure.md) |
| 3 | Audit all five records. Explain why a recent write can mislead you. | [Incident worksheet](exercises/investigation.md) |
| 4 | Optionally compare local rules with a model. | [Azure OpenAI](reference/model.md) |
| 5 | Review a one-link repair. Reject it once, then apply it and verify recovery. | [Offline repair](exercises/offline.md#4-reject-then-approve) or [Azure repair](exercises/azure.md#4-repair-and-verify) |
| 6 | Check for drift, delete the lab and account for leftover resources. | [Teardown](teardown.md) |

## What goes where

| Location | Responsibility |
| --- | --- |
| [offline/](../offline) | Two built-in Terraform objects and isolated local state |
| [azure/](../azure) | AzureRM infrastructure, cloud-init and VM probe |
| [modules/incident/](../modules/incident) | Shared address plan, DNS namespace and link selection |
| [environments/](../environments) | Healthy and faulty switch values for both roots |
| [evidence/](../evidence) | Reviewed, synthetic case with UTC timestamps |
| [Lab.ps1](../Lab.ps1) · [scripts/](../scripts) | Read the applied state, analyze records and generate snapshots |
| [dashboard/](../dashboard) | HTML, CSS and JavaScript assembled locally |
| [tests/](../tests) · [CI](../.github/workflows/checks.yml) | Local integration, mocked plans, browser and documentation checks |

For maintainers, see [testing and limitations](testing/lab-testing-guide.md), [costs](reference/costs.md) and [security](../SECURITY.md).

[Return to the quick start](../README.md)
