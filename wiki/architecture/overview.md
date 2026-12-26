# How the VM reaches Blob Storage

[Workbook](../README.md) / Architecture

The worker calls the usual account hostname. Azure DNS uses the private zone linked to the VNet to find the endpoint IP. The DNS service answers a question. The VM then opens a separate TLS connection to the endpoint.

![VNet and subnet topology with the intentionally removed DNS link](../../docs/images/architecture-overview.svg)

## Address plan

| Object | Address or setting | Purpose |
| --- | --- | --- |
| `vnet-lab` | `10.20.0.0/16` | One isolated VNet with Azure-provided DNS |
| `snet-workload` | `10.20.1.0/24` | Linux VM with a NIC security group, key-only authentication, no public IP |
| `snet-endpoints` | `10.20.2.0/24` | Private endpoint for the Blob subresource |
| `pe-blob` | `10.20.2.4` in the simulation | Azure assigns its own private IP. Use the actual Terraform output. |
| Private DNS zone | `privatelink.blob.core.windows.net` | The endpoint zone group maintains the A record. |
| `link-blob` | Auto-registration disabled | Makes the zone visible to the VNet. This is the only fault switch. |

## Three observations

```mermaid
sequenceDiagram
    participant VM as Linux VM
    participant DNS as Azure DNS
    participant PE as Private endpoint
    VM->>DNS: Query normal Blob hostname
    DNS-->>VM: Private endpoint IP
    VM->>PE: TLS 443 with the Blob hostname
    PE-->>VM: Valid certificate
    Note over VM,DNS: Learner removes the VNet link
    VM->>DNS: Repeat after cache expiry
    DNS-->>VM: Unexpected IP or no answer
    Note over VM,PE: Stop before connecting to the wrong address
    Note over VM,DNS: Learner restores the link
    VM->>DNS: Query the same hostname
    DNS-->>VM: Exact endpoint IP
    VM->>PE: Repeat verified TLS handshake
```

| Observation | Interpretation | Next check |
| --- | --- | --- |
| Approved endpoint, wrong IP | Endpoint approval and DNS visibility are separate. | Check the VNet link, zone and A record. |
| Right IP, TLS fails | Name resolution alone is insufficient. | Check NSG, routes, clock, certificate chain and SNI. |
| TLS passes, application gets HTTP 403 | The client reached an HTTPS service. Data authorization needs separate proof. | Review identity and role scope. Never open public access as a shortcut. |

The [VM probe](../../azure/probe.py) asks for IPv4 addresses and connects only when the exact expected IP is the sole answer. It checks the certificate using the normal hostname, never a private IP as the TLS name. The lab tests connectivity only. It creates no containers, uploads no data and grants no Blob data role.

The [Azure configuration](../../azure/main.tf) disables default outbound access and denies Internet egress on the VM NIC. The probe uses Ubuntu’s built-in Python runtime and writes a timestamped result to the serial log. No inbound SSH, paid Bastion, NAT, extension install or remote command is required. [Boot diagnostics](https://learn.microsoft.com/azure/virtual-machines/boot-diagnostics) is a proposed observation path that needs live validation.

[Microsoft’s private DNS troubleshooting guide](https://learn.microsoft.com/troubleshoot/azure/private-link/troubleshoot-private-endpoint-dns-resolution) covers public answers, negative caching and custom resolvers.

[Start offline](../exercises/offline.md) · [Start in Azure](../exercises/azure.md)
