# Investigate INC-042

[Workbook](../README.md) / Investigation

An archive worker stopped reaching Blob Storage. A colleague points to a recent network security group write. Decide whether that explains the failure before reading the proposed fix.

![The Resource Graph record opened from its citation in the incident view](../../docs/images/record.png)

## Collect and compare

1. Open **Overview** and note the expected endpoint IP and actual VM answer. Select **Link missing** on the network diagram.
2. In **Evidence**, filter by Activity Log. Compare the two write operations. Which record identifies a specific deletion?
3. Inspect the Azure Monitor baseline and failure. Did the VM contact the public address? Explain why TLS was skipped.
4. Open **ARG-12**. Verify that the scope, zone and VNet match the deletion. An absent row from a partial inventory would not establish a missing link.
5. Under **Claims and citations**, open each ID. Reject a diagnosis if a record is missing, contradicts it or refers to another resource.

The [fixture](../../evidence/INC-042.json) contains normalized, fictional Azure-shaped data. Azure Monitor represents a client probe, Activity Log records control-plane operations and Resource Graph represents a scoped inventory result. These are teaching records. No telemetry ingestion or live log query runs. All times are UTC. The Azure track shows real observations separately under **Repair & verify**.

## Incident notes

| Question | Your evidence |
| --- | --- |
| What last worked? | Record ID, timestamp, hostname, client and address |
| What changed? | Successful operation, target and relative time |
| What alternative did you rule out? | What an NSG write does and does not establish |
| What is the smallest reversible repair? | One Terraform resource address and expected counts |
| What closes the incident? | Actual DNS result, TLS outcome, protection settings and final plan |

<details>
<summary>Compare your reasoning with the incident review</summary>

| Time | ID | Finding |
| --- | --- | --- |
| 09:08 | `MON-01` | The original name resolves to `10.20.2.4`. Verified TLS succeeds. |
| 09:10 | `ACT-06` | An NSG write succeeded. There is no rule diff or denial in this record. |
| 09:12 | `ACT-07` | Deletion of the matching virtual network link succeeded. |
| 09:15 | `MON-03` | The same VM receives a different address. The probe declines to connect. |
| 09:18 | `ARG-12` | The endpoint remains approved, public access is disabled and the matching link count is zero. |

The missing VNet link explains why the name changed. A network rule could affect TLS independently, so test both DNS and TLS. Restore just the link and leave the NSG, zone group and storage firewall intact. The case is evidence for a hypothesis about the live lab. Confirm the live resource state before approving anything.

</details>

## Challenge the answer

An answer that recommends allowing public storage access should be rejected even if it restores traffic. A reference such as `ACT-99` is unknown. A reference to `ACT-06` is real but insufficient to diagnose the DNS change. The local tests cover both mistakes and a conflicting graph result.

[Optional model comparison](../reference/model.md) · [Offline approval](offline.md#4-reject-then-approve) · [Azure approval](azure.md#4-repair-and-verify)
