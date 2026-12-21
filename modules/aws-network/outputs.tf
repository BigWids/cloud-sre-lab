output "vpc_id" {
  value = aws_vpc.this.id
}

output "public_subnet_ids" {
  description = "Map of subnet name to subnet ID"
  value       = { for k, s in aws_subnet.public : k => s.id }
}

output "ssh_security_group_id" {
  value = aws_security_group.ssh.id
}
