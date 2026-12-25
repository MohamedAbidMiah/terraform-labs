output "db_instance_endpoint" {
  description = "Connection endpoint (address:port) of the RDS instance."
  value       = aws_db_instance.tf_app_database.endpoint
}

output "db_instance_port" {
  description = "Port on which the RDS instance accepts connections."
  value       = aws_db_instance.tf_app_database.port
}

output "db_password" {
  description = "Master password for the RDS instance."
  value       = var.db_password
  sensitive   = true
}