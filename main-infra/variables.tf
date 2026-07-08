# AWS region where all resources will be created
variable "aws_region" {
  default = "ap-south-1"
}

# Project name used to tag and name all resources
variable "project_name" {
  default = "terraform-aws-infra"
}

variable "instance_type" {
  default = "t3.micro"
}

# VPC network range - 65,536 possible IP addresses
variable "vpc_cidr" {
  default = "10.0.0.0/16"
}

# Public subnet in availability zone A
variable "public_subnet_1_cidr" {
  default = "10.0.1.0/24"
}

# Public subnet in availability zone B
variable "public_subnet_2_cidr" {
  default = "10.0.2.0/24"
}
