variable "subscription_id" {
  description = "Azure subscription ID (az account show --query id -o tsv)"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus"
}

variable "admin_cidr" {
  description = "Your public IP as x.x.x.x/32 (curl ifconfig.me)"
  type        = string
}

variable "vm_size" {
  description = "VM size; B1s is free-tier eligible"
  type        = string
  default     = "Standard_B1s"
}

variable "ssh_public_key_path" {
  description = "Path to your SSH public key"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}
