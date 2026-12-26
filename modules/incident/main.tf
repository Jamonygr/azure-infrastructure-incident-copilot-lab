terraform {
  required_version = ">= 1.15.8, < 2.0"
}

variable "inject_dns_fault" {
  description = "Remove only the Blob zone link during the fault exercise."
  type        = bool
  nullable    = false
}

locals {
  network = {
    vnet          = "10.20.0.0/16"
    workload      = "10.20.1.0/24"
    endpoints     = "10.20.2.0/24"
    zone          = "privatelink.blob.core.windows.net"
    endpoint_type = "blob"
  }
}

output "network" {
  description = "The address plan and DNS namespace used by both exercises."
  value       = local.network
}

output "links" {
  description = "One stable Terraform instance key when linked, no instances during the fault."
  value       = var.inject_dns_fault ? toset([]) : toset(["blob"])
}
