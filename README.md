# terraform-labs

A collection of AWS Terraform infrastructure labs.

## Labs

| Folder | Description |
| --- | --- |
| `01-vpc/` | VPC, Internet Gateway, public subnet, and route table |
| `02-sg-nacl/` | Web security group and public NACL rules |
| `03-ec2-iam/` | EC2 web server with IAM role for read-only S3 access and SSH key pair (supply your own key pair locally) |
| `04-s3-ebs/` | Versioned S3 bucket and extra EBS volume attached to EC2 |
| `05-lambda-cloudwatch/` | Lambda function triggered by a CloudWatch high-CPU alarm |
| `06-rds/` | Private subnets, DB subnet group, SG, and RDS MySQL instance (copy `terraform.tfvars.example` to `terraform.tfvars`) |
| `07-vpc-peering/` | Secondary VPC with VPC peering connection and routes |
| `08-msk-kafka/` | Amazon MSK (Kafka) cluster and security group |
| `10-mwaa-airflow/` | Amazon MWAA (Airflow) VPC, NAT gateway, S3 DAGs bucket, IAM execution role, and environment |

> Local state files (`*.tfstate*`), `.terraform/` directories, private SSH keys, `*.tfvars`, and packaged Lambda zip files are excluded via `.gitignore`.
