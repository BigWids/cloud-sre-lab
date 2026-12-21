output "vm_public_ip" {
  value = aws_instance.vm.public_ip
}

output "ssh_command" {
  value = "ssh ec2-user@${aws_instance.vm.public_ip}"
}

output "logs_bucket" {
  value = aws_s3_bucket.logs.bucket
}
