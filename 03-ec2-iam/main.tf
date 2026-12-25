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

data "aws_subnet" "public" {
  vpc_id = data.aws_vpc.main.id
  tags = {
    Name = "tf-public-subnet-1"
  }
}

data "aws_security_group" "web" {
  vpc_id = data.aws_vpc.main.id
  tags = {
    Name = "tf-web-sg"
  }
}

data "aws_ami" "amazon_linux_2" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "owner-alias"
    values = ["amazon"]
  }

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

resource "aws_iam_role" "ec2_s3_read_role" {
  name = "tf-ec2-s3-read-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
    }]
  })
}

resource "aws_iam_policy" "s3_readonly_policy" {
  name = "tf-s3-readonly-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          "arn:aws:s3:::*",
          "arn:aws:s3:::*/*"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "s3_attach" {
  role       = aws_iam_role.ec2_s3_read_role.name
  policy_arn = aws_iam_policy.s3_readonly_policy.arn
}

resource "aws_iam_instance_profile" "ec2_profile" {
  name = "tf-ec2-s3-read-profile"
  role = aws_iam_role.ec2_s3_read_role.name
}

resource "aws_key_pair" "ssh_key" {
  key_name   = "tf-key"
  public_key = file("${path.module}/public.pub")
}

resource "aws_instance" "web_server" {
  ami                    = data.aws_ami.amazon_linux_2.id
  instance_type          = "t3.micro"
  subnet_id              = data.aws_subnet.public.id
  vpc_security_group_ids = [data.aws_security_group.web.id]
  iam_instance_profile   = aws_iam_instance_profile.ec2_profile.name

  key_name = aws_key_pair.ssh_key.key_name

  root_block_device {
    volume_size = 8
    volume_type = "gp2"
  }


  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              yum install -y httpd
              systemctl start httpd
              systemctl enable httpd
              echo "<h1>Hello World from Terraform EC2 $(hostname -f)</h1>" > /var/www/html/index.html
              EOF

  tags = {
    Name = "tf-web-server"
  }
}