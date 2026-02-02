# Lambda Functions Configuration for Spin Wheel Contest Application
# This file defines all Lambda function resources and their configurations

# Lambda functions are serverless compute services that run code in response to events
# In this application, Lambda functions handle API requests from API Gateway
# Key concepts:
# - Runtime: The programming language and version (Python 3.11)
# - Handler: The function entry point (file.function_name)
# - Environment Variables: Configuration passed to the function at runtime
# - IAM Role: Permissions the function has to access AWS services
# - CloudWatch Logs: Automatic logging for monitoring and debugging

# Data source to create zip archives of Lambda function code
# Terraform uses this to package the Python code into deployment packages
data "archive_file" "add_name_lambda" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda/add_name"
  output_path = "${path.module}/.terraform/lambda_packages/add_name.zip"
}

data "archive_file" "delete_name_lambda" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda/delete_name"
  output_path = "${path.module}/.terraform/lambda_packages/delete_name.zip"
}

data "archive_file" "list_names_lambda" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda/list_names"
  output_path = "${path.module}/.terraform/lambda_packages/list_names.zip"
}

data "archive_file" "upload_csv_lambda" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda/upload_csv"
  output_path = "${path.module}/.terraform/lambda_packages/upload_csv.zip"
}

# Lambda Function: add-name
# Handles POST /names requests to add a new participant name
# This function generates a UUID, creates a timestamp, and stores the name in DynamoDB
resource "aws_lambda_function" "add_name" {
  # Function name includes environment for multi-environment deployments
  function_name = "${var.environment}-${var.project_name}-add-name"

  # Description helps identify the function's purpose in the AWS console
  description = "Add a new participant name to the contest"

  # IAM role that grants this function permissions to access AWS services
  # The role is defined in iam.tf and includes DynamoDB and CloudWatch permissions
  role = aws_iam_role.lambda_execution_role.arn

  # Handler specifies the entry point: filename.function_name
  # For lambda_function.py with lambda_handler function, use "lambda_function.lambda_handler"
  handler = "lambda_function.lambda_handler"

  # Runtime specifies the Python version
  # Python 3.11 is the latest stable version with good performance
  runtime = "python3.11"

  # Deployment package containing the Lambda function code
  # Terraform automatically uploads this zip file when it changes
  filename         = data.archive_file.add_name_lambda.output_path
  source_code_hash = data.archive_file.add_name_lambda.output_base64sha256

  # Memory allocation in MB (128 MB is sufficient for simple operations)
  # Lambda pricing is based on memory allocation and execution time
  memory_size = 128

  # Timeout in seconds (30 seconds is more than enough for DynamoDB operations)
  # Functions are terminated if they exceed this duration
  timeout = 30

  # Environment variables passed to the Lambda function at runtime
  # These allow the function to know which DynamoDB table to use
  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.names.name
    }
  }

  # Tags for resource organization and cost tracking
  tags = {
    Name        = "${var.environment}-${var.project_name}-add-name"
    Description = "Lambda function to add participant names"
  }
}

# Lambda Function: delete-name
# Handles DELETE /names/{id} requests to remove a participant name
# This function scans DynamoDB to find the item by ID and deletes it
resource "aws_lambda_function" "delete_name" {
  function_name = "${var.environment}-${var.project_name}-delete-name"
  description   = "Delete a participant name from the contest"
  role          = aws_iam_role.lambda_execution_role.arn
  handler       = "lambda_function.lambda_handler"
  runtime       = "python3.11"

  filename         = data.archive_file.delete_name_lambda.output_path
  source_code_hash = data.archive_file.delete_name_lambda.output_base64sha256

  memory_size = 128
  timeout     = 30

  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.names.name
    }
  }

  tags = {
    Name        = "${var.environment}-${var.project_name}-delete-name"
    Description = "Lambda function to delete participant names"
  }
}

# Lambda Function: list-names
# Handles GET /names requests to retrieve all participant names
# This function scans the entire DynamoDB table and returns sorted results
resource "aws_lambda_function" "list_names" {
  function_name = "${var.environment}-${var.project_name}-list-names"
  description   = "List all participant names in the contest"
  role          = aws_iam_role.lambda_execution_role.arn
  handler       = "lambda_function.lambda_handler"
  runtime       = "python3.11"

  filename         = data.archive_file.list_names_lambda.output_path
  source_code_hash = data.archive_file.list_names_lambda.output_base64sha256

  memory_size = 128
  timeout     = 30

  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.names.name
    }
  }

  tags = {
    Name        = "${var.environment}-${var.project_name}-list-names"
    Description = "Lambda function to list all participant names"
  }
}

# Lambda Function: upload-csv
# Handles POST /upload-csv requests to bulk import names from CSV files
# This function parses CSV content, validates format, and batch writes to DynamoDB
resource "aws_lambda_function" "upload_csv" {
  function_name = "${var.environment}-${var.project_name}-upload-csv"
  description   = "Process CSV uploads and bulk insert participant names"
  role          = aws_iam_role.lambda_execution_role.arn
  handler       = "lambda_function.lambda_handler"
  runtime       = "python3.11"

  filename         = data.archive_file.upload_csv_lambda.output_path
  source_code_hash = data.archive_file.upload_csv_lambda.output_base64sha256

  # Slightly more memory for CSV processing (still minimal)
  memory_size = 256

  # Longer timeout for processing large CSV files
  timeout = 60

  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.names.name
    }
  }

  tags = {
    Name        = "${var.environment}-${var.project_name}-upload-csv"
    Description = "Lambda function to process CSV uploads"
  }
}

# CloudWatch Log Groups for Lambda Functions
# These log groups store Lambda execution logs for monitoring and debugging
# By creating them explicitly, we can control retention and permissions

# Log Group for add-name Lambda
resource "aws_cloudwatch_log_group" "add_name_logs" {
  # Log group name follows AWS Lambda convention: /aws/lambda/<function-name>
  name = "/aws/lambda/${aws_lambda_function.add_name.function_name}"

  # Retention period in days (7 days is sufficient for development)
  # Adjust this for production environments based on compliance requirements
  retention_in_days = 7

  tags = {
    Name        = "${var.environment}-${var.project_name}-add-name-logs"
    Description = "CloudWatch logs for add-name Lambda function"
  }
}

# Log Group for delete-name Lambda
resource "aws_cloudwatch_log_group" "delete_name_logs" {
  name              = "/aws/lambda/${aws_lambda_function.delete_name.function_name}"
  retention_in_days = 7

  tags = {
    Name        = "${var.environment}-${var.project_name}-delete-name-logs"
    Description = "CloudWatch logs for delete-name Lambda function"
  }
}

# Log Group for list-names Lambda
resource "aws_cloudwatch_log_group" "list_names_logs" {
  name              = "/aws/lambda/${aws_lambda_function.list_names.function_name}"
  retention_in_days = 7

  tags = {
    Name        = "${var.environment}-${var.project_name}-list-names-logs"
    Description = "CloudWatch logs for list-names Lambda function"
  }
}

# Log Group for upload-csv Lambda
resource "aws_cloudwatch_log_group" "upload_csv_logs" {
  name              = "/aws/lambda/${aws_lambda_function.upload_csv.function_name}"
  retention_in_days = 7

  tags = {
    Name        = "${var.environment}-${var.project_name}-upload-csv-logs"
    Description = "CloudWatch logs for upload-csv Lambda function"
  }
}

# Outputs for Lambda Function ARNs
# These ARNs will be used by API Gateway to integrate with the Lambda functions
output "add_name_lambda_arn" {
  description = "ARN of the add-name Lambda function"
  value       = aws_lambda_function.add_name.arn
}

output "add_name_lambda_invoke_arn" {
  description = "Invoke ARN of the add-name Lambda function (for API Gateway integration)"
  value       = aws_lambda_function.add_name.invoke_arn
}

output "delete_name_lambda_arn" {
  description = "ARN of the delete-name Lambda function"
  value       = aws_lambda_function.delete_name.arn
}

output "delete_name_lambda_invoke_arn" {
  description = "Invoke ARN of the delete-name Lambda function (for API Gateway integration)"
  value       = aws_lambda_function.delete_name.invoke_arn
}

output "list_names_lambda_arn" {
  description = "ARN of the list-names Lambda function"
  value       = aws_lambda_function.list_names.arn
}

output "list_names_lambda_invoke_arn" {
  description = "Invoke ARN of the list-names Lambda function (for API Gateway integration)"
  value       = aws_lambda_function.list_names.invoke_arn
}

output "upload_csv_lambda_arn" {
  description = "ARN of the upload-csv Lambda function"
  value       = aws_lambda_function.upload_csv.arn
}

output "upload_csv_lambda_invoke_arn" {
  description = "Invoke ARN of the upload-csv Lambda function (for API Gateway integration)"
  value       = aws_lambda_function.upload_csv.invoke_arn
}
