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

resource "aws_subnet" "private_subnet_1" {
  vpc_id                  = data.aws_vpc.main.id
  cidr_block              = var.private_subnet_cidrs[0]
  availability_zone       = var.availability_zones[0]
  map_public_ip_on_launch = false

  tags = {
    Name = "tf-private-subnet-1"
  }
}

resource "aws_subnet" "private_subnet_2" {
  vpc_id                  = data.aws_vpc.main.id
  cidr_block              = var.private_subnet_cidrs[1]
  availability_zone       = var.availability_zones[1]
  map_public_ip_on_launch = false

  tags = {
    Name = "tf-private-subnet-2"
  }
}

resource "aws_route_table" "private" {
  vpc_id = data.aws_vpc.main.id

  tags = {
    Name = "tf-private-rt"
  }
}

resource "aws_route_table_association" "private_subnet_1" {
  subnet_id      = aws_subnet.private_subnet_1.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "private_subnet_2" {
  subnet_id      = aws_subnet.private_subnet_2.id
  route_table_id = aws_route_table.private.id
}

resource "aws_db_subnet_group" "tf_db_subnet_group" {
  name = "tf-db-subnet-group"
  subnet_ids = [
    aws_subnet.private_subnet_1.id,
    aws_subnet.private_subnet_2.id,
  ]

  tags = {
    Name = "tf-db-subnet-group"
  }
}

data "aws_security_group" "web_sg" {
  name   = "tf-web-sg"
  vpc_id = data.aws_vpc.main.id
}

resource "aws_security_group" "tf_db_sg" {
  name        = "tf-db-sg"
  description = "Allow MySQL port 3306 traffic only from tf-web-sg"
  vpc_id      = data.aws_vpc.main.id

  ingress {
    description     = "MySQL from tf-web-sg"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [data.aws_security_group.web_sg.id]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "tf-db-sg"
  }
}

resource "aws_db_instance" "tf_app_database" {
  identifier             = "tf-app-database"
  allocated_storage      = 20
  storage_type           = "gp2"
  engine                 = "mysql"
  engine_version         = "8.0"
  instance_class         = "db.t3.micro"
  db_name                = "myappdb"
  username               = "adminuser"
  password               = var.db_password
  db_subnet_group_name   = aws_db_subnet_group.tf_db_subnet_group.name
  vpc_security_group_ids = [aws_security_group.tf_db_sg.id]
  skip_final_snapshot    = true
  publicly_accessible    = false
  multi_az               = false

  tags = {
    Name = "tf-app-database"
  }
}