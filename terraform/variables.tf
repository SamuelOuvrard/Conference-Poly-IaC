# Terraform Variables for Spin Wheel Contest Application
# These variables allow customization of the deployment environment

variable "environment" {
  description = "Environment name (dev, test, prod)"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "Environment must be dev, test, or prod."
  }
}

variable "aws_region" {
  description = "AWS region for resource deployment"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name for resource tagging and naming"
  type        = string
  default     = "spin-wheel-contest"
}

# Common tags to be applied to all resources
# These tags help with cost tracking, resource management, and organization
locals {
  common_tags = {
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }
}
