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

data "aws_instance" "web_server" {
    tags = {
        Name = "tf-web-server"
    }
    filter {
    name   = "instance-state-name"
    values = ["running"]
  }
}

resource "random_pet" "bucket_suffix" {
  length    = 2
  separator = "-"
}

resource "aws_s3_bucket" "app_data" {
  count  = 2
  bucket = "tf-app-data-bucket-${random_pet.bucket_suffix.id}-${count.index}"

  tags = {
    Name = "tf-app-data-bucket-${count.index}"
  }
}

resource "aws_s3_bucket_versioning" "app_data_versioning" {
  count  = 2
  bucket = aws_s3_bucket.app_data[count.index].id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_ebs_volume" "tf_extra_data_volume" {
  availability_zone = data.aws_instance.web_server.availability_zone
  size              = 1
  type              = "gp2"

  tags = {
    Name = "tf-extra-data-volume"
  }
}

resource "aws_volume_attachment" "ebs_attach" {
  device_name = "/dev/sdh"
  volume_id   = aws_ebs_volume.tf_extra_data_volume.id
  instance_id = data.aws_instance.web_server.id
}