# Security and lab boundaries

Use a disposable group under your control. Never run this exercise in a shared or production network. The VM has no public IP. Its NIC has a deny-inbound rule and an Internet egress deny. Only the DNS link is toggled. Avoid public endpoint workarounds.

## Secrets and local files

- Use interactive Azure CLI sign-in and scoped access. Keep the SSH private key outside the repository. Pass only the public key for provisioning. The example contains no credentials.
- Protect your workstation and local state. [Terraform can store sensitive values](https://developer.hashicorp.com/terraform/language/manage-sensitive-data) in plaintext even when outputs are marked sensitive. Avoid synchronized folders and shared machines. State, backups, variable files, reports, plans and tokens must stay out of Git and model prompts.
- Use only a reviewed copy of this project. The scripts trust your local files. A case hash catches accidental fixture changes. It does not authenticate a modified checkout.
- Only a named Terraform output is read. The model path accepts the original synthetic fixture only and uses a temporary Entra token. Raw model responses are not evaluated. Model prose is untrusted. Verify claims and use only the documented commands.
- The dashboard is local and read-only. Its run ID and timestamp help distinguish old evidence. Anyone who receives the HTML can see its embedded data. Avoid sharing Azure snapshots or the full serial log.
- Apply only after inspecting a fresh plan in a clean shell. Do not set automatic approval or run scripts that pipe approval into a real apply. CI has read-only repository permissions, no Azure OIDC token and no deployment jobs.

## Scanner review

Trivy 0.72.0 identified the following tradeoffs in the Azure configuration. The project keeps them visible. No broad scanner exclusion is configured.

| Finding | Decision and boundary |
| --- | --- |
| AZU-0010 · High | The rule recommends a trusted Microsoft services bypass. This isolated storage account needs no service exception. Keep public access off, network default Deny and bypass None. Reassess if adding a service that requires access. |
| AZU-0057 · Medium | Storage Analytics logging is absent. This exercise uses synthetic telemetry, no business data and no live ingestion. A production workload needs appropriate data-plane monitoring and retention. |
| AZU-0058 · Low | Locally redundant storage limits cost. The disposable case has no durability or regional recovery requirement. |

The probe verifies transport to Blob Storage. It does not test data access, application authorization, tenant governance or disaster recovery. No resources are safe to leave running indefinitely. [Review cleanup](wiki/teardown.md).

## Reporting an issue

Do not post secrets, state, real log excerpts or private infrastructure identifiers in issues. For a suspected leak, revoke the credential first and use a private reporting channel with the maintainer. Report only redacted reproduction steps and the affected revision.
