variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-2"
}

variable "admin_cidr" {
  description = "Your public IP as x.x.x.x/32 (curl ifconfig.me)"
  type        = string
}

variable "instance_type" {
  description = "EC2 size; t3.micro is free-tier eligible in most regions"
  type        = string
  default     = "t3.micro"
}

variable "ssh_public_key_path" {
  description = "Path to your SSH public key"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}
