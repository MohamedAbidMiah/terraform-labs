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

resource "aws_vpc" "tf_peer_vpc" {
  cidr_block = "10.1.0.0/16"

  tags = {
    Name = "tf-peer-vpc"
  }
}

resource "aws_subnet" "tf_peer_subnet_1" {
  vpc_id            = aws_vpc.tf_peer_vpc.id
  cidr_block        = "10.1.1.0/24"
  availability_zone = "us-east-1a"

  tags = {
    Name = "tf-peer-subnet-1"
  }
}

resource "aws_vpc_peering_connection" "tf_vpc_peering" {
  vpc_id      = data.aws_vpc.main.id
  peer_vpc_id = aws_vpc.tf_peer_vpc.id
  auto_accept = false

  tags = {
    Name = "tf-vpc-peering"
  }
}

resource "aws_vpc_peering_connection_accepter" "tf_peer_accept" {
  vpc_peering_connection_id = aws_vpc_peering_connection.tf_vpc_peering.id
  auto_accept               = true

  tags = {
    Name = "tf-peer-accept"
  }
}

data "aws_route_table" "public_rt" {
  vpc_id = data.aws_vpc.main.id

  tags = {
    Name = "tf-public-rt"
  }
}

resource "aws_route" "main_to_peer" {
  route_table_id            = data.aws_route_table.public_rt.id
  destination_cidr_block    = aws_vpc.tf_peer_vpc.cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.tf_vpc_peering.id
}

resource "aws_route_table" "tf_peer_rt" {
  vpc_id = aws_vpc.tf_peer_vpc.id

  tags = {
    Name = "tf-peer-rt"
  }
}

resource "aws_route_table_association" "tf_peer_subnet_1_assoc" {
  subnet_id      = aws_subnet.tf_peer_subnet_1.id
  route_table_id = aws_route_table.tf_peer_rt.id
}

resource "aws_route" "peer_to_main" {
  route_table_id            = aws_route_table.tf_peer_rt.id
  destination_cidr_block    = data.aws_vpc.main.cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.tf_vpc_peering.id
}