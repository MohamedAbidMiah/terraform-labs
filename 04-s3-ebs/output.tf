output "s3_bucket_names" {
  description = "The globally unique names of the created S3 object storage buckets."
  value       = aws_s3_bucket.app_data[*].id
}

output "ebs_volume_id" {
  description = "The AWS ID of the extra EBS block storage volume."
  value       = aws_ebs_volume.tf_extra_data_volume.id
}