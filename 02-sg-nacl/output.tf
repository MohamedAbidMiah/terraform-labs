output "web_sg_id" {
  description = "The ID of the Web Security Group"
  value       = aws_security_group.web_sg.id
}

output "public_nacl_id" {
  description = "The ID of the Public NACL"
  value       = aws_network_acl.public_nacl.id
}