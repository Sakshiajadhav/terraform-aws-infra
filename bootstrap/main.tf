# Tell Terraform to use AWS and which region
provider "aws" {
  region = "ap-south-1"
}

# Store Terraform state remotely in S3 instead of locally
terraform {
  backend "s3" {
    bucket         = "terraform-state-sakshi-244161592310"
    key            = "bootstrap/terraform.tfstate"
    region         = "ap-south-1"
    use_lockfile   = true
    encrypt        = true
  }
}

# Create S3 bucket to store Terraform state remotely
resource "aws_s3_bucket" "terraform_state" {
  bucket = "terraform-state-sakshi-244161592310"

  # Prevent accidental deletion of this bucket
  lifecycle {
    prevent_destroy = true
  }
}

# Enable versioning so we can see history of state files
resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Block all public access to state bucket - security best practice
resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket                  = aws_s3_bucket.terraform_state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Enable encryption for state file - security best practice
resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Create DynamoDB table for state locking
resource "aws_dynamodb_table" "terraform_locks" {
  name         = "terraform-state-locks"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"

  # LockID is the key Terraform uses to lock state
  attribute {
    name = "LockID"
    type = "S"
  }
}
