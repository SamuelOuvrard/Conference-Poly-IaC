# Implementation Plan: Terraform-Deployed Spin Wheel Contest Application

## Overview

This implementation plan breaks down the development of a serverless spin wheel contest application into discrete coding tasks. The application will be deployed to AWS using Terraform, with Python Lambda functions for the backend and HTML/CSS/JavaScript for the frontend. Tasks are organized to build incrementally, with testing integrated throughout.

## Tasks

- [x] 1. Set up project structure and Terraform configuration files
  - Create directory structure: `terraform/`, `lambda/`, `frontend/`
  - Create `terraform/main.tf`, `terraform/variables.tf`, `terraform/outputs.tf`
  - Define variables for environment, region, and project name
  - Add resource tags configuration
  - _Requirements: 1.8, 1.10_

- [x] 2. Implement DynamoDB table with Terraform
  - Create `terraform/dynamodb.tf`
  - Define DynamoDB table resource with partition key "id" and sort key "timestamp"
  - Configure PAY_PER_REQUEST billing mode
  - Add tags for Environment and Project
  - _Requirements: 1.1, 1.2, 1.8_

- [x] 3. Implement IAM roles and policies with Terraform
  - Create `terraform/iam.tf`
  - Define Lambda execution role
  - Attach policies for DynamoDB read/write permissions
  - Attach policies for CloudWatch Logs permissions
  - Attach policies for S3 read permissions
  - _Requirements: 1.7_

- [ ] 4. Implement add-name Lambda function
  - [x] 4.1 Create `lambda/add_name/lambda_function.py`
    - Implement handler function to parse request body
    - Generate UUID v4 for id
    - Get current timestamp in milliseconds
    - Validate name is non-empty string
    - Put item to DynamoDB
    - Return success response with created record
    - Add error handling with try-except blocks
    - Add CloudWatch logging
    - _Requirements: 2.1, 2.4, 2.5, 8.1, 8.2, 8.3, 8.4_

  - [ ]* 4.2 Write property test for add-name function
    - **Property 1: Add-List Round Trip**
    - **Validates: Requirements 2.1, 2.3**
    - Test that any valid name added can be retrieved via list
    - Use hypothesis library with 100+ iterations
    - _Requirements: 2.1, 2.3_

  - [ ]* 4.3 Write unit tests for add-name function
    - Test successful name addition
    - Test empty name rejection (Property 7)
    - Test whitespace-only name rejection
    - Test error response format
    - Mock DynamoDB using moto library
    - _Requirements: 2.1, 2.4, 2.5_

- [ ] 5. Implement delete-name Lambda function
  - [x] 5.1 Create `lambda/delete_name/lambda_function.py`
    - Implement handler function to extract id from path parameters
    - Validate id is present
    - Query DynamoDB to find item by id (scan operation)
    - Delete item from DynamoDB
    - Return success response
    - Add error handling for not found and DynamoDB errors
    - Add CloudWatch logging
    - _Requirements: 2.2, 2.4, 2.5, 8.1, 8.2, 8.3, 8.4_

  - [ ]* 5.2 Write property test for delete-name function
    - **Property 2: Delete Removes Name**
    - **Validates: Requirements 2.2, 2.3**
    - Test that any deleted name no longer appears in list
    - Use hypothesis library with 100+ iterations
    - _Requirements: 2.2, 2.3_

  - [ ]* 5.3 Write unit tests for delete-name function
    - Test successful deletion
    - Test deleting non-existent id returns 404
    - Test error response format
    - Mock DynamoDB using moto library
    - _Requirements: 2.2, 2.4, 2.5_

- [ ] 6. Implement list-names Lambda function
  - [x] 6.1 Create `lambda/list_names/lambda_function.py`
    - Implement handler function to scan DynamoDB table
    - Sort results by timestamp descending
    - Return array of name records as JSON
    - Add error handling for DynamoDB errors
    - Add CloudWatch logging
    - _Requirements: 2.3, 2.4, 2.5, 8.1, 8.2, 8.3, 8.4_

  - [ ]* 6.2 Write unit tests for list-names function
    - Test listing empty table
    - Test listing multiple names
    - Test sorting by timestamp
    - Test error response format
    - Mock DynamoDB using moto library
    - _Requirements: 2.3, 2.4, 2.5_

- [ ] 7. Implement upload-csv Lambda function
  - [x] 7.1 Create `lambda/upload_csv/lambda_function.py`
    - Implement handler function to parse CSV content from request body
    - Validate CSV format (header row "Name")
    - Parse CSV rows and skip empty rows
    - Generate UUID and timestamp for each name
    - Batch write items to DynamoDB (25 items per batch)
    - Return success response with count
    - Add error handling for invalid CSV format
    - Add CloudWatch logging
    - _Requirements: 3.1, 3.2, 3.3, 3.4, 3.5, 8.1, 8.2, 8.3, 8.4, 8.5_

  - [ ]* 7.2 Write property test for CSV upload completeness
    - **Property 3: CSV Upload Completeness**
    - **Validates: Requirements 3.1, 3.3, 3.4**
    - Test that CSV with N names results in N names in database
    - Test that returned count equals N
    - Use hypothesis library with 100+ iterations
    - _Requirements: 3.1, 3.3, 3.4_

  - [ ]* 7.3 Write property test for CSV parsing correctness
    - **Property 4: CSV Parsing Correctness**
    - **Validates: Requirements 3.1, 5.2**
    - Test that CSV parsing extracts correct names
    - Test whitespace trimming
    - Use hypothesis library with 100+ iterations
    - _Requirements: 3.1, 5.2_

  - [ ]* 7.4 Write unit tests for upload-csv function
    - Test valid CSV upload
    - Test invalid CSV format (missing header)
    - Test empty CSV file
    - Test CSV with special characters
    - Test error response format
    - Mock DynamoDB using moto library
    - _Requirements: 3.2, 3.5, 8.5_

- [x] 8. Implement Lambda functions with Terraform
  - Create `terraform/lambda.tf`
  - Define Lambda function resources for all four functions
  - Configure Python 3.11 runtime
  - Set environment variables (TABLE_NAME)
  - Attach IAM execution role
  - Configure CloudWatch Log Groups
  - Package Lambda code as zip files
  - _Requirements: 1.3, 1.7_

- [x] 9. Implement S3 bucket with Terraform
  - Create `terraform/s3.tf`
  - Define S3 bucket resource for CSV uploads
  - Configure lifecycle policy to delete files after 1 day
  - Add bucket tags
  - Configure bucket to not be publicly accessible
  - _Requirements: 1.6, 3.6_

- [x] 10. Implement API Gateway with Terraform
  - Create `terraform/api_gateway.tf`
  - Define HTTP API Gateway resource
  - Configure CORS for all origins
  - Create routes: POST /names, DELETE /names/{id}, GET /names, POST /upload-csv
  - Integrate routes with Lambda functions (proxy integration)
  - Add stage and deployment configuration
  - _Requirements: 1.4, 1.5_

- [x] 11. Configure Terraform outputs
  - Update `terraform/outputs.tf`
  - Output API Gateway URL
  - Output DynamoDB table name
  - Output S3 bucket name
  - _Requirements: 1.9_

- [x] 12. Checkpoint - Verify Terraform configuration
  - Run `terraform init` and `terraform validate`
  - Review Terraform plan output
  - Ensure all resources are properly configured
  - Ask user if questions arise

- [x] 13. Implement frontend HTML structure
  - Create `frontend/index.html`
  - Add HTML structure for three main sections:
    - Name management section (input, button, list)
    - CSV upload section (file input, preview, upload button)
    - Spin wheel section (canvas/SVG, spin button, winner display)
  - Add semantic HTML elements
  - Include meta tags for responsive design
  - _Requirements: 4.1, 5.1, 6.1_

- [x] 14. Implement frontend CSS styling
  - Create `frontend/styles.css`
  - Implement professional color scheme (blues and greens)
  - Style name management interface
  - Style CSV upload interface
  - Style spin wheel interface
  - Add responsive design media queries
  - Add loading state styles
  - Add button hover and focus states
  - Add smooth animations for spin wheel
  - _Requirements: 7.1, 7.2, 7.3, 7.4_

- [x] 15. Implement frontend API client
  - [x] 15.1 Create `frontend/config.js`
    - Define API base URL configuration
    - Export configuration object
    - _Requirements: 11.3_

  - [x] 15.2 Create `frontend/app.js` with API client functions
    - Implement `addName(name)` function (POST to /names)
    - Implement `deleteName(id)` function (DELETE to /names/{id})
    - Implement `listNames()` function (GET from /names)
    - Implement `uploadCSV(csvContent)` function (POST to /upload-csv)
    - Add error handling for network failures
    - Add retry logic with exponential backoff
    - Add CORS headers
    - _Requirements: 2.1, 2.2, 2.3, 3.1_

- [x] 16. Implement name management UI logic
  - Add to `frontend/app.js`
  - Implement state management for names array
  - Implement `loadNames()` function to fetch and display names
  - Implement `handleAddName()` function for add button click
  - Implement `handleDeleteName(id)` function for delete button click
  - Add loading state management
  - Add DOM manipulation to update name list
  - Add input validation (non-empty, max length)
  - _Requirements: 4.1, 4.2, 4.3, 4.4_

- [x] 17. Implement CSV upload UI logic
  - Add to `frontend/app.js`
  - Implement CSV file reading with FileReader API
  - Implement CSV parsing for preview
  - Implement CSV validation (check header, format)
  - Implement `handleCSVUpload()` function
  - Display preview of parsed names
  - Display validation errors
  - Refresh name list after successful upload
  - Display error messages on failure
  - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5, 5.6_

- [x] 18. Implement spin wheel visualization
  - [x] 18.1 Add spin wheel rendering to `frontend/app.js`
    - Create canvas or SVG element for wheel
    - Implement function to draw wheel segments for each name
    - Update wheel when names list changes
    - Handle empty names list (disable spin button)
    - _Requirements: 6.1, 6.7_

  - [x] 18.2 Implement spin wheel animation logic
    - Implement `spinWheel()` function
    - Calculate random rotation (multiple full rotations + offset)
    - Animate wheel rotation using CSS transform or canvas animation
    - Implement easing function for realistic deceleration
    - _Requirements: 6.2_

  - [x] 18.3 Implement winner selection and display
    - Calculate winner based on final wheel position
    - Display winner name with visual highlighting
    - Show options to delete winner or keep for next spin
    - Implement delete winner functionality
    - Implement keep winner functionality
    - _Requirements: 6.3, 6.4, 6.5, 6.6_

  - [ ]* 18.4 Write property test for spin wheel selection validity
    - **Property 5: Spin Wheel Selection Validity**
    - **Validates: Requirements 6.3**
    - Test that selected winner is always from the input list
    - Use fast-check library with 100+ iterations
    - _Requirements: 6.3_

- [ ]* 19. Write property test for unique ID generation
  - **Property 6: Unique ID Generation**
  - **Validates: Requirements 2.1, 3.3**
  - Test that multiple names added have unique IDs
  - Test that CSV upload generates unique IDs
  - Use hypothesis library with 100+ iterations
  - _Requirements: 2.1, 3.3_

- [x] 20. Create documentation
  - [x] 20.1 Create `README.md`
    - Add project overview
    - Add architecture diagram (text-based)
    - Add prerequisites section
    - Add setup instructions (terraform init, plan, apply)
    - Add API endpoint documentation
    - Add CSV format specification
    - Add deployment instructions
    - Add cleanup instructions (terraform destroy)
    - _Requirements: 9.1, 9.4, 11.1, 11.2, 11.3, 11.4, 11.5_

  - [x] 20.2 Create `sample.csv`
    - Add sample CSV file with 10-15 names
    - Include header row "Name"
    - Use realistic names for testing
    - _Requirements: 9.5_

  - [x] 20.3 Create `requirements.txt` (if needed)
    - List Python dependencies for Lambda functions
    - Include boto3, moto (for testing)
    - _Requirements: 9.6_

- [x] 21. Add educational comments to Terraform code
  - Review all Terraform files
  - Add comments explaining key infrastructure concepts
  - Explain resource dependencies
  - Explain IAM permissions
  - Explain API Gateway integration
  - _Requirements: 9.2_

- [x] 22. Add educational comments to Lambda code
  - Review all Lambda function files
  - Add comments explaining business logic
  - Explain AWS service interactions
  - Explain error handling patterns
  - _Requirements: 9.3_

- [x] 23. Final checkpoint - Integration testing
  - Deploy infrastructure using Terraform
  - Test all API endpoints using curl or Postman
  - Test frontend functionality in browser
  - Test CSV upload end-to-end
  - Test spin wheel functionality
  - Verify error handling
  - Ensure all tests pass
  - Ask user if questions arise

## Notes

- Tasks marked with `*` are optional and can be skipped for faster MVP
- Lambda functions use Python 3.11 runtime
- Frontend uses vanilla JavaScript (no framework)
- All infrastructure is defined in Terraform
- Property tests validate universal correctness properties
- Unit tests validate specific examples and edge cases
- Educational comments are included throughout for learning purposes
