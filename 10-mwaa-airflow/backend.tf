terraform {
  backend "s3" {
    bucket  = "my-tfstate-bucket-123456789012"
    key     = "assignment-10/terraform.tfstate"
    region  = "us-east-1"
    profile = "admin"
  }
}
