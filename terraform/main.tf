# Main Terraform Configuration for Spin Wheel Contest Application
# This file defines the core infrastructure setup and provider configuration

# Terraform Configuration Block
# Specifies the required Terraform version and required providers
terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# AWS Provider Configuration
# Configures the AWS provider with the specified region
# The region can be customized via the aws_region variable
provider "aws" {
  region = var.aws_region

  # Default tags applied to all resources created by this provider
  # This ensures consistent tagging across all AWS resources
  default_tags {
    tags = local.common_tags
  }
}

# Resource definitions will be added in subsequent tasks:
# - DynamoDB table (dynamodb.tf)
# - Lambda functions (lambda.tf)
# - API Gateway (api_gateway.tf)
# - S3 bucket (s3.tf)
# - IAM roles and policies (iam.tf)
