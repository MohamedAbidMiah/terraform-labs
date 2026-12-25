terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.73.0"
    }
  }
}

provider "aws" {
  region  = "us-east-1"
  profile = "admin"
}


data "aws_vpc" "main" {
  tags = {
    Name = "tf-main-vpc"
  }
}

data "aws_subnets" "public" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.main.id]
  }

  filter {
    name   = "map-public-ip-on-launch"
    values = ["true"]
  }
}

data "aws_security_group" "web_sg" {
  vpc_id = data.aws_vpc.main.id

  filter {
    name   = "group-name"
    values = ["tf-web-sg"]
  }
}

resource "aws_security_group" "tf_msk_sg" {
  name        = "tf-msk-sg"
  description = "Security group for Amazon MSK Kafka brokers"
  vpc_id      = data.aws_vpc.main.id

  ingress {
    description     = "Kafka plaintext from tf-web-sg"
    from_port       = 9092
    to_port         = 9092
    protocol        = "tcp"
    security_groups = [data.aws_security_group.web_sg.id]
  }

  ingress {
    description     = "Kafka TLS from tf-web-sg"
    from_port       = 9094
    to_port         = 9094
    protocol        = "tcp"
    security_groups = [data.aws_security_group.web_sg.id]
  }

  ingress {
    description = "Allow all broker-to-broker traffic within tf-msk-sg"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "tf-msk-sg"
  }
}

resource "aws_msk_cluster" "tf_kafka_cluster" {
  cluster_name           = "tf-kafka-cluster"
  kafka_version          = "3.6.0"
  number_of_broker_nodes = 2

  broker_node_group_info {
    instance_type   = "kafka.t3.small"
    client_subnets  = data.aws_subnets.public.ids
    security_groups = [aws_security_group.tf_msk_sg.id]

    storage_info {
      ebs_storage_info {
        volume_size = 10
      }
    }
  }

  encryption_info {
    encryption_in_transit {
      client_broker = "TLS_PLAINTEXT"
      in_cluster    = true
    }
  }

  tags = {
    Name = "tf-kafka-cluster"
  }
}