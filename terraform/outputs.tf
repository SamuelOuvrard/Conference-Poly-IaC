# Terraform Outputs for Spin Wheel Contest Application
# These outputs provide important information after deployment

output "api_gateway_url" {
  description = "Base URL for API Gateway endpoints - use this in frontend config.js"
  value       = aws_apigatewayv2_api.main.api_endpoint
}

output "dynamodb_table_name" {
  description = "Name of the DynamoDB table storing participant names"
  value       = aws_dynamodb_table.names.name
}

output "s3_bucket_name" {
  description = "Name of the S3 bucket for CSV uploads"
  value       = aws_s3_bucket.csv_uploads.bucket
}

output "environment" {
  description = "Deployment environment"
  value       = var.environment
}

output "region" {
  description = "AWS region where resources are deployed"
  value       = var.aws_region
}
