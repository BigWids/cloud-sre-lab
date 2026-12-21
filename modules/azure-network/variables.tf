variable "name" {
  description = "Short name used in resource names"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "resource_group_name" {
  description = "Resource group to deploy into"
  type        = string
}

variable "address_space" {
  description = "VNet CIDR"
  type        = string
  default     = "10.10.0.0/16"
}

variable "subnets" {
  description = "Map of subnet name to CIDR"
  type        = map(string)
  default = {
    app = "10.10.1.0/24"
  }
}

variable "admin_cidr" {
  description = "CIDR allowed to SSH in (your home IP as x.x.x.x/32)"
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource"
  type        = map(string)
  default     = {}
}
