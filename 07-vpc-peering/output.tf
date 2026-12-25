output "vpc_peering_id" {
  description = "ID of the VPC peering connection between tf-main-vpc and tf-peer-vpc."
  value       = aws_vpc_peering_connection.tf_vpc_peering.id
}

output "peer_vpc_id" {
  description = "ID of the second VPC (tf-peer-vpc)."
  value       = aws_vpc.tf_peer_vpc.id
}