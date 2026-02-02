# IAM Roles and Policies for Lambda Functions
# This file defines the IAM roles and policies that grant Lambda functions
# permissions to access AWS services (DynamoDB, CloudWatch Logs, S3)

# IAM Role for Lambda Execution
# This role is assumed by Lambda functions to execute and access AWS services
# The assume_role_policy defines which service (Lambda) can assume this role
resource "aws_iam_role" "lambda_execution_role" {
  name = "${var.environment}-${var.project_name}-lambda-role"

  # Trust Policy (Assume Role Policy)
  # This policy allows the Lambda service to assume this role
  # When a Lambda function executes, it assumes this role to get permissions
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name        = "${var.environment}-${var.project_name}-lambda-role"
    Description = "Execution role for Lambda functions in the spin wheel contest application"
  }
}

# IAM Policy for DynamoDB Access
# This policy grants read and write permissions to the DynamoDB table
# Lambda functions need these permissions to manage participant names
resource "aws_iam_policy" "lambda_dynamodb_policy" {
  name        = "${var.environment}-${var.project_name}-lambda-dynamodb-policy"
  description = "Allows Lambda functions to read and write to DynamoDB table"

  # Policy Document
  # Defines specific DynamoDB actions that Lambda functions can perform
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          # Read Operations
          "dynamodb:GetItem",      # Retrieve a single item by key
          "dynamodb:Query",        # Query items using partition key
          "dynamodb:Scan",         # Scan entire table (used by list-names)
          "dynamodb:BatchGetItem", # Retrieve multiple items in a single request

          # Write Operations
          "dynamodb:PutItem",       # Create or replace an item
          "dynamodb:UpdateItem",    # Update an existing item
          "dynamodb:DeleteItem",    # Delete an item by key
          "dynamodb:BatchWriteItem" # Write multiple items (used by CSV upload)
        ]
        # Resource ARN restricts permissions to only our specific table
        # This follows the principle of least privilege
        Resource = aws_dynamodb_table.names.arn
      }
    ]
  })

  tags = {
    Name        = "${var.environment}-${var.project_name}-lambda-dynamodb-policy"
    Description = "DynamoDB access policy for Lambda functions"
  }
}

# IAM Policy for CloudWatch Logs
# This policy allows Lambda functions to write logs to CloudWatch
# Essential for debugging, monitoring, and troubleshooting
resource "aws_iam_policy" "lambda_cloudwatch_policy" {
  name        = "${var.environment}-${var.project_name}-lambda-cloudwatch-policy"
  description = "Allows Lambda functions to write logs to CloudWatch"

  # Policy Document
  # Grants permissions to create log groups, streams, and write log events
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          # Log Group Management
          "logs:CreateLogGroup", # Create a new log group for the Lambda function

          # Log Stream Management
          "logs:CreateLogStream", # Create a new log stream within a log group

          # Log Event Management
          "logs:PutLogEvents" # Write log events to a log stream
        ]
        # Resource ARN pattern allows access to all log groups for this project
        # The pattern matches: /aws/lambda/<environment>-<project>-*
        Resource = "arn:aws:logs:${var.aws_region}:*:log-group:/aws/lambda/${var.environment}-${var.project_name}-*:*"
      }
    ]
  })

  tags = {
    Name        = "${var.environment}-${var.project_name}-lambda-cloudwatch-policy"
    Description = "CloudWatch Logs access policy for Lambda functions"
  }
}

# IAM Policy for S3 Access
# This policy grants read permissions to the S3 bucket used for CSV uploads
# Lambda functions need to read CSV files from S3 for processing
resource "aws_iam_policy" "lambda_s3_policy" {
  name        = "${var.environment}-${var.project_name}-lambda-s3-policy"
  description = "Allows Lambda functions to read from S3 bucket"

  # Policy Document
  # Grants read-only access to the CSV uploads bucket
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          # Object Read Operations
          "s3:GetObject",       # Read object content
          "s3:GetObjectVersion" # Read specific object version
        ]
        # Resource ARN restricts access to objects in our specific bucket
        # The /* at the end means all objects within the bucket
        Resource = "${aws_s3_bucket.csv_uploads.arn}/*"
      },
      {
        Effect = "Allow"
        Action = [
          # Bucket Operations
          "s3:ListBucket" # List objects in the bucket
        ]
        # Resource ARN for the bucket itself (without /*)
        Resource = aws_s3_bucket.csv_uploads.arn
      }
    ]
  })

  tags = {
    Name        = "${var.environment}-${var.project_name}-lambda-s3-policy"
    Description = "S3 read access policy for Lambda functions"
  }
}

# Attach DynamoDB Policy to Lambda Role
# This attachment grants the Lambda execution role DynamoDB permissions
resource "aws_iam_role_policy_attachment" "lambda_dynamodb_attachment" {
  role       = aws_iam_role.lambda_execution_role.name
  policy_arn = aws_iam_policy.lambda_dynamodb_policy.arn
}

# Attach CloudWatch Logs Policy to Lambda Role
# This attachment grants the Lambda execution role CloudWatch Logs permissions
resource "aws_iam_role_policy_attachment" "lambda_cloudwatch_attachment" {
  role       = aws_iam_role.lambda_execution_role.name
  policy_arn = aws_iam_policy.lambda_cloudwatch_policy.arn
}

# Attach S3 Policy to Lambda Role
# This attachment grants the Lambda execution role S3 read permissions
resource "aws_iam_role_policy_attachment" "lambda_s3_attachment" {
  role       = aws_iam_role.lambda_execution_role.name
  policy_arn = aws_iam_policy.lambda_s3_policy.arn
}

# Output the Lambda Execution Role ARN
# This ARN will be used when creating Lambda functions
output "lambda_execution_role_arn" {
  description = "ARN of the Lambda execution role"
  value       = aws_iam_role.lambda_execution_role.arn
}
