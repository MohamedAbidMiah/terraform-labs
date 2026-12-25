output "mwaa_environment_name" {
  description = "Name of the Amazon MWAA environment."
  value       = aws_mwaa_environment.tf_airflow_environment.name
}

output "mwaa_webserver_url" {
  description = "Airflow web UI URL for the MWAA environment."
  value       = aws_mwaa_environment.tf_airflow_environment.webserver_url
}