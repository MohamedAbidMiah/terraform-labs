output "msk_cluster_arn" {
  description = "ARN of the Amazon MSK cluster."
  value       = aws_msk_cluster.tf_kafka_cluster.arn
}

output "zookeeper_connect_string" {
  description = "Apache ZooKeeper connection string for the MSK cluster."
  value       = aws_msk_cluster.tf_kafka_cluster.zookeeper_connect_string
}

output "bootstrap_brokers_tls" {
  description = "TLS bootstrap broker endpoints (port 9094) for the MSK cluster."
  value       = aws_msk_cluster.tf_kafka_cluster.bootstrap_brokers_tls
}

output "bootstrap_brokers_plaintext" {
  description = "Plaintext bootstrap broker endpoints (port 9092) for the MSK cluster."
  value       = aws_msk_cluster.tf_kafka_cluster.bootstrap_brokers
}