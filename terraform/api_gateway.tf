# API Gateway Configuration for Spin Wheel Contest Application
# This file defines the HTTP API Gateway that provides RESTful endpoints
# for the frontend to interact with Lambda functions

# HTTP API Gateway is a simpler, lower-cost alternative to REST API Gateway
# Key Features:
# - Lower per-request pricing compared to REST API
# - Built-in CORS support
# - Automatic deployment and stage management
# - Lambda proxy integration for simplified request/response handling

# API Gateway HTTP API Resource
# This is the main API Gateway that routes HTTP requests to Lambda functions
resource "aws_apigatewayv2_api" "main" {
  # API name includes environment for multi-environment deployments
  name = "${var.environment}-${var.project_name}-api"

  # Protocol type: HTTP API (not WebSocket)
  protocol_type = "HTTP"

  # Description helps identify the API's purpose in the AWS console
  description = "HTTP API for Spin Wheel Contest Application"

  # CORS Configuration
  # Allows the frontend (running in a browser) to make cross-origin requests
  # This is essential for Single Page Applications (SPAs)
  cors_configuration {
    # Allow requests from any origin (suitable for demo/development)
    # In production, restrict this to specific domains (e.g., ["https://example.com"])
    allow_origins = ["*"]

    # Allow these HTTP methods
    # OPTIONS is required for CORS preflight requests
    allow_methods = ["GET", "POST", "DELETE", "OPTIONS"]

    # Allow these headers in requests
    # Content-Type is required for JSON payloads
    allow_headers = ["Content-Type", "Authorization"]

    # Allow credentials (cookies, authorization headers)
    # Set to false since we're not using authentication in this demo
    allow_credentials = false

    # How long (in seconds) the browser can cache the CORS preflight response
    # 3600 seconds = 1 hour
    max_age = 3600
  }

  tags = {
    Name        = "${var.environment}-${var.project_name}-api"
    Description = "HTTP API Gateway for the spin wheel contest application"
  }
}

# API Gateway Stage
# A stage is a named reference to a deployment of the API
# Common stage names: dev, test, prod, v1, v2
resource "aws_apigatewayv2_stage" "default" {
  # Reference to the API Gateway
  api_id = aws_apigatewayv2_api.main.id

  # Stage name - using $default for automatic deployment
  # The $default stage is automatically deployed when routes are updated
  name = "$default"

  # Auto-deploy: Automatically deploy changes when routes are updated
  # This simplifies deployment by eliminating manual deployment steps
  auto_deploy = true

  # Access logging configuration (optional, commented out for cost savings)
  # Uncomment these lines to enable detailed access logs in CloudWatch
  # access_log_settings {
  #   destination_arn = aws_cloudwatch_log_group.api_gateway_logs.arn
  #   format = jsonencode({
  #     requestId      = "$context.requestId"
  #     ip             = "$context.identity.sourceIp"
  #     requestTime    = "$context.requestTime"
  #     httpMethod     = "$context.httpMethod"
  #     routeKey       = "$context.routeKey"
  #     status         = "$context.status"
  #     protocol       = "$context.protocol"
  #     responseLength = "$context.responseLength"
  #   })
  # }

  tags = {
    Name        = "${var.environment}-${var.project_name}-api-stage"
    Description = "Default stage for the API Gateway"
  }
}

# Lambda Integration: add-name
# This integration connects the API Gateway route to the add-name Lambda function
# Proxy integration passes the entire HTTP request to Lambda and returns the Lambda response
resource "aws_apigatewayv2_integration" "add_name" {
  api_id = aws_apigatewayv2_api.main.id

  # Integration type: Lambda proxy integration
  # This passes the full HTTP request to Lambda as an event object
  # Lambda must return a response in the API Gateway format
  integration_type = "AWS_PROXY"

  # URI of the Lambda function to invoke
  # Uses the invoke_arn which includes the function version/alias
  integration_uri = aws_lambda_function.add_name.invoke_arn

  # HTTP method used to invoke the integration (always POST for Lambda)
  integration_method = "POST"

  # Payload format version for Lambda proxy integration
  # Version 2.0 provides a simpler, more consistent event format
  payload_format_version = "2.0"

  description = "Integration with add-name Lambda function"
}

# Lambda Integration: delete-name
resource "aws_apigatewayv2_integration" "delete_name" {
  api_id                 = aws_apigatewayv2_api.main.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.delete_name.invoke_arn
  integration_method     = "POST"
  payload_format_version = "2.0"
  description            = "Integration with delete-name Lambda function"
}

# Lambda Integration: list-names
resource "aws_apigatewayv2_integration" "list_names" {
  api_id                 = aws_apigatewayv2_api.main.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.list_names.invoke_arn
  integration_method     = "POST"
  payload_format_version = "2.0"
  description            = "Integration with list-names Lambda function"
}

# Lambda Integration: upload-csv
resource "aws_apigatewayv2_integration" "upload_csv" {
  api_id                 = aws_apigatewayv2_api.main.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.upload_csv.invoke_arn
  integration_method     = "POST"
  payload_format_version = "2.0"
  description            = "Integration with upload-csv Lambda function"
}

# Route: POST /names
# This route handles requests to add a new participant name
resource "aws_apigatewayv2_route" "add_name" {
  api_id = aws_apigatewayv2_api.main.id

  # Route key: HTTP method + path
  # Matches POST requests to /names
  route_key = "POST /names"

  # Target: The integration to invoke when this route is matched
  # Format: integrations/<integration-id>
  target = "integrations/${aws_apigatewayv2_integration.add_name.id}"
}

# Route: DELETE /names/{id}
# This route handles requests to delete a participant name by ID
resource "aws_apigatewayv2_route" "delete_name" {
  api_id = aws_apigatewayv2_api.main.id

  # Route key with path parameter
  # {id} is a path parameter that will be passed to the Lambda function
  route_key = "DELETE /names/{id}"

  target = "integrations/${aws_apigatewayv2_integration.delete_name.id}"
}

# Route: GET /names
# This route handles requests to list all participant names
resource "aws_apigatewayv2_route" "list_names" {
  api_id = aws_apigatewayv2_api.main.id

  # Route key: GET method for retrieving data
  route_key = "GET /names"

  target = "integrations/${aws_apigatewayv2_integration.list_names.id}"
}

# Route: POST /upload-csv
# This route handles CSV file upload requests
resource "aws_apigatewayv2_route" "upload_csv" {
  api_id = aws_apigatewayv2_api.main.id

  # Route key: POST method for uploading data
  route_key = "POST /upload-csv"

  target = "integrations/${aws_apigatewayv2_integration.upload_csv.id}"
}

# Lambda Permission: add-name
# This permission allows API Gateway to invoke the add-name Lambda function
# Without this permission, API Gateway would receive a 403 Forbidden error
resource "aws_lambda_permission" "add_name_api_gateway" {
  # Statement ID: Unique identifier for this permission
  statement_id = "AllowAPIGatewayInvoke"

  # Action: The AWS Lambda action to allow
  action = "lambda:InvokeFunction"

  # Function name: The Lambda function to grant permission to
  function_name = aws_lambda_function.add_name.function_name

  # Principal: The AWS service that is allowed to invoke the function
  principal = "apigateway.amazonaws.com"

  # Source ARN: Restrict permission to only this specific API Gateway
  # Format: arn:aws:execute-api:region:account-id:api-id/*/*
  # The /* /* allows all stages and routes (can be restricted further if needed)
  source_arn = "${aws_apigatewayv2_api.main.execution_arn}/*/*"
}

# Lambda Permission: delete-name
resource "aws_lambda_permission" "delete_name_api_gateway" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.delete_name.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.main.execution_arn}/*/*"
}

# Lambda Permission: list-names
resource "aws_lambda_permission" "list_names_api_gateway" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.list_names.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.main.execution_arn}/*/*"
}

# Lambda Permission: upload-csv
resource "aws_lambda_permission" "upload_csv_api_gateway" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.upload_csv.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.main.execution_arn}/*/*"
}

# Output: API Gateway URL
# This is the base URL for all API endpoints
# The frontend will use this URL to make API requests
output "api_gateway_endpoint" {
  description = "Base URL for API Gateway endpoints - use this in frontend config.js"
  value       = aws_apigatewayv2_api.main.api_endpoint
}

# Output: API Gateway ID
output "api_gateway_id" {
  description = "ID of the API Gateway"
  value       = aws_apigatewayv2_api.main.id
}

# Output: API Gateway Execution ARN
output "api_gateway_execution_arn" {
  description = "Execution ARN of the API Gateway (for Lambda permissions)"
  value       = aws_apigatewayv2_api.main.execution_arn
}
