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

resource "aws_vpc" "mwaa_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "tf-mwaa-vpc"
  }
}

resource "aws_subnet" "mwaa_public_1" {
  vpc_id                  = aws_vpc.mwaa_vpc.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "tf-mwaa-public-subnet-1"
  }
}

resource "aws_subnet" "mwaa_public_2" {
  vpc_id                  = aws_vpc.mwaa_vpc.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = "us-east-1b"
  map_public_ip_on_launch = true

  tags = {
    Name = "tf-mwaa-public-subnet-2"
  }
}

resource "aws_subnet" "mwaa_private_1" {
  vpc_id                  = aws_vpc.mwaa_vpc.id
  cidr_block              = "10.0.3.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = false

  tags = {
    Name = "tf-mwaa-private-subnet-1"
  }
}

resource "aws_subnet" "mwaa_private_2" {
  vpc_id                  = aws_vpc.mwaa_vpc.id
  cidr_block              = "10.0.4.0/24"
  availability_zone       = "us-east-1b"
  map_public_ip_on_launch = false

  tags = {
    Name = "tf-mwaa-private-subnet-2"
  }
}

resource "aws_internet_gateway" "mwaa_igw" {
  vpc_id = aws_vpc.mwaa_vpc.id

  tags = {
    Name = "tf-mwaa-igw"
  }
}

resource "aws_eip" "mwaa_nat_eip" {
  domain = "vpc"

  tags = {
    Name = "tf-mwaa-nat-eip"
  }
}

resource "aws_nat_gateway" "mwaa_nat" {
  allocation_id = aws_eip.mwaa_nat_eip.id
  subnet_id     = aws_subnet.mwaa_public_1.id

  tags = {
    Name = "tf-mwaa-nat-gw"
  }

  depends_on = [aws_internet_gateway.mwaa_igw]
}

resource "aws_route_table" "mwaa_public_rt" {
  vpc_id = aws_vpc.mwaa_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.mwaa_igw.id
  }

  tags = {
    Name = "tf-mwaa-public-rt"
  }
}

resource "aws_route_table_association" "mwaa_public_1_assoc" {
  subnet_id      = aws_subnet.mwaa_public_1.id
  route_table_id = aws_route_table.mwaa_public_rt.id
}

resource "aws_route_table_association" "mwaa_public_2_assoc" {
  subnet_id      = aws_subnet.mwaa_public_2.id
  route_table_id = aws_route_table.mwaa_public_rt.id
}

resource "aws_route_table" "mwaa_private_rt" {
  vpc_id = aws_vpc.mwaa_vpc.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.mwaa_nat.id
  }

  tags = {
    Name = "tf-mwaa-private-rt"
  }
}

resource "aws_route_table_association" "mwaa_private_1_assoc" {
  subnet_id      = aws_subnet.mwaa_private_1.id
  route_table_id = aws_route_table.mwaa_private_rt.id
}

resource "aws_route_table_association" "mwaa_private_2_assoc" {
  subnet_id      = aws_subnet.mwaa_private_2.id
  route_table_id = aws_route_table.mwaa_private_rt.id
}

resource "random_pet" "mwaa_bucket_suffix" {
  length = 2
}

resource "aws_s3_bucket" "mwaa_dags" {
  bucket = "tf-mwaa-dags-bucket-${random_pet.mwaa_bucket_suffix.id}"

  tags = {
    Name = "tf-mwaa-dags-bucket"
  }
}

resource "aws_s3_bucket_versioning" "mwaa_dags_versioning" {
  bucket = aws_s3_bucket.mwaa_dags.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_object" "mwaa_dags_folder" {
  bucket = aws_s3_bucket.mwaa_dags.id
  key    = "dags/"
}

resource "aws_s3_object" "mwaa_plugins_folder" {
  bucket = aws_s3_bucket.mwaa_dags.id
  key    = "plugins/"
}

data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "mwaa_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type = "Service"
      identifiers = [
        "airflow.amazonaws.com",
        "airflow-env.amazonaws.com",
      ]
    }

    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "mwaa_execution_role" {
  name               = "tf-mwaa-execution-role"
  assume_role_policy = data.aws_iam_policy_document.mwaa_assume_role.json

  tags = {
    Name = "tf-mwaa-execution-role"
  }
}

data "aws_iam_policy_document" "mwaa_execution_policy" {
  statement {
    sid       = "CloudWatchMetrics"
    effect    = "Allow"
    actions   = ["cloudwatch:PutMetricData"]
    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "cloudwatch:namespace"
      values   = ["AmazonMWAA"]
    }
  }

  statement {
    sid    = "S3BucketList"
    effect = "Allow"
    actions = [
      "s3:ListBucket",
      "s3:GetBucketLocation",
      "s3:GetBucketVersioning",
    ]
    resources = [aws_s3_bucket.mwaa_dags.arn]
  }

  statement {
    sid    = "S3ObjectsRead"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:GetObjectVersion",
    ]
    resources = ["${aws_s3_bucket.mwaa_dags.arn}/*"]
  }

  statement {
    sid    = "CloudWatchLogs"
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:CreateLogGroup",
      "logs:PutLogEvents",
      "logs:GetLogEvents",
      "logs:GetLogRecord",
      "logs:GetLogGroupFields",
      "logs:FilterLogEvents",
    ]
    resources = [
      "arn:aws:logs:us-east-1:${data.aws_caller_identity.current.account_id}:log-group:airflow-tf-airflow-environment-*"
    ]
  }

  statement {
    sid    = "SQSCeleryQueues"
    effect = "Allow"
    actions = [
      "sqs:SendMessage",
      "sqs:ChangeMessageVisibility",
      "sqs:DeleteMessage",
      "sqs:GetQueueAttributes",
      "sqs:GetQueueUrl",
      "sqs:ReceiveMessage",
    ]
    resources = [
      "arn:aws:sqs:us-east-1:${data.aws_caller_identity.current.account_id}:airflow-celery-*"
    ]
  }

  statement {
    sid    = "KMSEncryptDecrypt"
    effect = "Allow"
    actions = [
      "kms:Encrypt",
      "kms:Decrypt",
      "kms:ReEncrypt*",
      "kms:GenerateDataKey*",
      "kms:DescribeKey",
    ]
    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "kms:ViaService"
      values = [
        "sqs.us-east-1.amazonaws.com",
        "s3.us-east-1.amazonaws.com",
      ]
    }
  }
}

resource "aws_iam_policy" "mwaa_execution_policy" {
  name        = "tf-mwaa-execution-policy"
  description = "Least-privilege execution policy for Amazon MWAA environment tf-airflow-environment"
  policy      = data.aws_iam_policy_document.mwaa_execution_policy.json
}

resource "aws_iam_role_policy_attachment" "mwaa_execution_attach" {
  role       = aws_iam_role.mwaa_execution_role.name
  policy_arn = aws_iam_policy.mwaa_execution_policy.arn
}

resource "aws_security_group" "mwaa_sg" {
  name        = "tf-mwaa-sg"
  description = "Security group for Amazon MWAA environment"
  vpc_id      = aws_vpc.mwaa_vpc.id

  ingress {
    description = "Allow HTTPS from anywhere for Airflow web UI"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Allow all traffic within the MWAA security group"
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
    Name = "tf-mwaa-sg"
  }
}

resource "aws_mwaa_environment" "tf_airflow_environment" {
  name                  = "tf-airflow-environment"
  airflow_version       = "2.11.2"
  environment_class     = "mw1.small"
  execution_role_arn    = aws_iam_role.mwaa_execution_role.arn
  source_bucket_arn     = aws_s3_bucket.mwaa_dags.arn
  dag_s3_path           = "dags"
  webserver_access_mode = "PUBLIC_ONLY"

  network_configuration {
    subnet_ids         = [aws_subnet.mwaa_private_1.id, aws_subnet.mwaa_private_2.id]
    security_group_ids = [aws_security_group.mwaa_sg.id]
  }

  tags = {
    Name = "tf-airflow-environment"
  }

depends_on = [
    aws_iam_policy.mwaa_execution_policy,
    aws_iam_role_policy_attachment.mwaa_execution_attach,
    aws_s3_bucket_versioning.mwaa_dags_versioning,
    aws_s3_object.mwaa_dags_folder,
    aws_s3_object.mwaa_plugins_folder,
    aws_nat_gateway.mwaa_nat,
  ]
}