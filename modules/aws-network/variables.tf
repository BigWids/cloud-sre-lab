variable "name" {
  description = "Short name used in resource names"
  type        = string
}

variable "cidr_block" {
  description = "VPC CIDR"
  type        = string
  default     = "10.20.0.0/16"
}

variable "public_subnets" {
  description = "Map of subnet name to CIDR and availability zone"
  type = map(object({
    cidr = string
    az   = string
  }))
  default = {
    a = { cidr = "10.20.1.0/24", az = "us-east-1a" }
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
