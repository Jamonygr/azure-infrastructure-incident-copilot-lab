# Lab testing guide

[Workbook](../README.md) / Testing

Use a clean checkout and a fresh PowerShell 7.2+ shell. The default tests never need an Azure subscription. Leave personal variable files and cloud credentials out of the test environment.

## Repeatable checks

```powershell
$env:CHECKPOINT_DISABLE = '1'
terraform fmt -check -recursive
pwsh -NoProfile -File ./tests/Run.ps1
python -B ./tests/probe_test.py
python -B ./tests/docs.py
```

Use Python 3.10+ and Node.js 20+ for the last two checks. Without Internet access, use `pwsh -NoProfile -File ./tests/Run.ps1 -SkipAzureMocks`. The Azure provider schema requires an initial download or a configured mirror. The local exercise uses only built-in resources.

| Check | Expected outcome |
| --- | --- |
| [Local integration](../../tests/Run.ps1) | Temporary Terraform root creates two objects. The fault deletes one, rejection changes nothing, approval restores one, the final plan is clean and teardown empties state. |
| [Offline plans](../../offline/tests/link.tftest.hcl) | Three stages preserve the same endpoint and private access. |
| [Mocked Azure plans](../../azure/tests/private_path.tftest.hcl) | Four tests cover baseline, isolated fault, safe recovery and invalid input. No Azure provider apply. |
| [Evidence and approval](../../scripts/Incident.ps1) | Reject unrelated, duplicated and unknown citations, conflicting or missing records and unsupported repairs. |
| [Probe checks](../../tests/probe_test.py) | Public, mixed or missing answers never trigger a connection. Correct IP still requires valid TLS with the original hostname. |
| [Dashboard](../../tests/dashboard.cjs) | Five widths, keyboard navigation, citation dialogs, filters, repair review and no remote requests. |
| [Documentation](../../tests/docs.py) | Local references, fences, SVG descriptions and dashboard syntax pass. |

Automated confirmation input in the test harness is confined to a disposable copy of the built-in local simulation. The harness refuses external providers there. It never approves an Azure plan. All Azure `run` blocks specify `command = plan` and use `mock_provider`. Terraform tests otherwise [default to apply](https://developer.hashicorp.com/terraform/language/tests).

## Browser test

Use the pinned Playwright version in an ignored tools directory. No browser package is needed to use the dashboard itself.

```powershell
./Lab.ps1 -Demo
npm install --prefix .lab/qa --ignore-scripts --no-audit --no-fund playwright@1.57.0
$env:NODE_PATH = (Resolve-Path .lab/qa/node_modules).Path
node .lab/qa/node_modules/playwright/cli.js install chromium --only-shell
node tests/dashboard.cjs
pwsh -NoProfile -File ./tests/Run.ps1 -SkipAzureMocks -TestDashboard
```

Add `--capture` to regenerate the two documentation screenshots from synthetic data only. Compare the output before committing.

## Troubleshooting

| Symptom | Check next |
| --- | --- |
| No applied output or wrong stage | Run `terraform -chdir=offline output -json lab` or use the Azure root. A plan alone changes no state. Capture Baseline before Incident and Incident before Recovery. |
| Dashboard still shows a fault | Reopen the generated path printed by `Lab.ps1`. Check the mode, generation time and revision. The HTML file is a snapshot. |
| Old baseline rejected | A new topology or VM can reuse the previous IP. Re-establish a healthy baseline after every rebuild. |
| DNS still returns the old IP | Wait for cache expiry and link provisioning. Verify the VNet, link, zone group and A record. A custom resolver may need conditional forwarding. |
| Azure observation times out | Check VM boot diagnostics and permissions. Look for recent `IC_PROBE` lines in the serial log. Verify UTC clock, image bootstrap and probe service. Never share raw logs. |
| TLS fails at the right address | Inspect routes, egress rules, system clock and trust chain. Do not skip certificate validation. |
| The model is unavailable | The incident and approval exercise still work without `-UseModel`. |
| The plan proposes extra changes | Reject it. Verify the subscription, current directory, variable file and state before proceeding. |

## Validation limits

Local tests do not establish SKU capacity, pricing, RBAC, policy compliance, private DNS propagation, guest bootstrap, serial-log freshness or service reachability in a real subscription. Mocks test the configuration, not the Azure API. The optional model test uses a stubbed response. Live Azure and paid model calls are outside CI.

A separate authorized [Azure run](../exercises/azure.md) must collect new DNS and TLS observations for all three stages and confirm an empty resource inventory after [teardown](../teardown.md). Treat missing observations as unverified. Report skipped checks explicitly.

[Security and scanner findings](../../SECURITY.md) · [Contributing](../../CONTRIBUTING.md)
