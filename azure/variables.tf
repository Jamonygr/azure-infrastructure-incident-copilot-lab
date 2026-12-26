variable "subscription_id" {
  description = "Explicit subscription ID. Verify it against az account show before planning."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$", var.subscription_id))
    error_message = "Use an Azure subscription GUID."
  }
}

variable "resource_group_name" {
  description = "Existing, dedicated, empty resource group. Its location sets the lab region."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^[A-Za-z0-9_-]{1,80}$", var.resource_group_name))
    error_message = "Use a simple lab group name with letters, digits, hyphens or underscores."
  }
}

variable "lab_id" {
  description = "Unique lowercase suffix for the globally unique ic<suffix> storage account."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^[a-z0-9]{6,16}$", var.lab_id))
    error_message = "Use 6 to 16 lowercase letters and digits."
  }
}

variable "ssh_public_key" {
  description = "One public RSA key line, 2048 bits or larger. Never provide a private key."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^ssh-rsa [A-Za-z0-9+/=]+( [^\r\n]*)?$", trimspace(var.ssh_public_key)))
    error_message = "Supply only an OpenSSH RSA public key."
  }
}

variable "vm_size" {
  description = "Small Ubuntu-compatible SKU. Check capacity, region and price first."
  type        = string
  default     = "Standard_B1s"
  nullable    = false
}

variable "inject_dns_fault" {
  description = "Set true only for the missing DNS link exercise."
  type        = bool
  default     = false
  nullable    = false
}
