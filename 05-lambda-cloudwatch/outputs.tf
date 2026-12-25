output "cw_alarm_name" {
  description = "The name of the CloudWatch CPU alarm."
  value       = aws_cloudwatch_metric_alarm.tf_cpu_high_alarm.alarm_name
}

output "lambda_function_name" {
  description = "The name of the Lambda CPU alarm logger function."
  value       = aws_lambda_function.cpu_alarm_logger.function_name
}