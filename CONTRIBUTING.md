# Contributing

Start with the [workbook](wiki/README.md) and [test guide](wiki/testing/lab-testing-guide.md). Keep the case fictional and both roots independent. Changes to the fault must preserve the one-link repair and the private access controls.

## Before opening a pull request

1. Run the tests from a clean checkout with no personal variable files. Keep Azure tests mocked and in plan mode.
2. Run `terraform fmt -recursive` and `tflint --recursive`. Review `trivy config azure` against [the documented tradeoffs](SECURITY.md).
3. Refresh generated references with terraform-docs 0.25.1 after initializing the Azure root without its backend.

   ```powershell
   foreach ($root in 'offline','azure','modules/incident') {
       terraform-docs markdown table --output-file TERRAFORM.md --output-mode replace $root
   }
   ```

4. Run `actionlint` and `gitleaks git --staged --redact`. Inspect the complete staged diff, including screenshots and generated files. Do not publish user-specific state or real Azure output.
5. Explain what you changed, what you verified and what remains untested. Include before-and-after screenshots for visual changes. Use only the bundled preview for public assets.

The evidence checksum covers UTF-8 text with normalized LF endings and surrounding whitespace trimmed. When changing the synthetic records, independently check each value, update the expected hash in [Incident.ps1](scripts/Incident.ps1) and extend tests and citations together. Never substitute production data.

[Lab checks](.github/workflows/checks.yml) run on pushes to main, pull requests and manual dispatch. The workflow pins actions and checks release digests. It never deploys to Azure or sends records to a model.
