# Upload CSV Lambda Function

## Overview

This Lambda function handles POST requests to the `/upload-csv` endpoint to bulk import participant names from CSV files into the DynamoDB table.

## Features

### CSV Parsing
- Validates CSV format with required header row "Name" (case-insensitive)
- Parses names from CSV rows
- Skips empty rows automatically
- Trims whitespace from names
- Validates name length (max 100 characters)

### Data Processing
- Generates unique UUID v4 for each name
- Creates timestamp for each entry
- Batch writes to DynamoDB (25 items per batch)
- Implements retry logic for unprocessed items

### Error Handling
- Comprehensive validation of request body
- Specific error messages for CSV format issues
- DynamoDB error handling with logging
- Appropriate HTTP status codes (400 for client errors, 500 for server errors)
- CloudWatch logging for all operations

## API Specification

### Request Format

```json
POST /upload-csv
Content-Type: application/json

{
  "csv_content": "Name\nAlice Johnson\nBob Smith\nCarol Williams"
}
```

### Success Response

```json
HTTP 200 OK
Content-Type: application/json

{
  "message": "CSV processed successfully",
  "count": 3
}
```

### Error Response

```json
HTTP 400 Bad Request
Content-Type: application/json

{
  "error": "CSV header must be \"Name\""
}
```

## CSV Format

The CSV file must follow this format:

```csv
Name
Alice Johnson
Bob Smith
Carol Williams
```

**Requirements:**
- First row must be header with text "Name"
- Subsequent rows contain one name per row
- Empty rows are automatically skipped
- Names are trimmed of leading/trailing whitespace
- Maximum 100 characters per name

## Environment Variables

- `TABLE_NAME`: DynamoDB table name (default: `contest-spin-wheel-names`)

## IAM Permissions Required

- `dynamodb:BatchWriteItem` on the DynamoDB table
- `logs:CreateLogGroup`
- `logs:CreateLogStream`
- `logs:PutLogEvents`

## Testing

Run unit tests:
```bash
cd lambda/upload_csv
python3 test_lambda_function.py
```

Run integration tests:
```bash
cd lambda/upload_csv
python3 test_integration.py
```

## Requirements Validation

This implementation satisfies the following requirements:

- **3.1**: Parse CSV content from request body ✅
- **3.2**: Validate CSV format (header row "Name") ✅
- **3.3**: Generate unique IDs for each name ✅
- **3.4**: Return count of inserted names ✅
- **3.5**: Return error message for invalid CSV format ✅
- **8.1**: CloudWatch logging ✅
- **8.2**: Appropriate HTTP status codes ✅
- **8.3**: JSON response body with error messages ✅
- **8.4**: DynamoDB error handling ✅
- **8.5**: Specific CSV validation error messages ✅

## Example Usage

```python
import json

# Valid CSV upload
event = {
    'body': json.dumps({
        'csv_content': 'Name\nAlice Johnson\nBob Smith\nCarol Williams'
    })
}

response = lambda_handler(event, None)
# Returns: {'statusCode': 200, 'body': '{"message": "CSV processed successfully", "count": 3}'}

# Invalid CSV format
event = {
    'body': json.dumps({
        'csv_content': 'FirstName\nAlice Johnson'
    })
}

response = lambda_handler(event, None)
# Returns: {'statusCode': 400, 'body': '{"error": "CSV header must be \"Name\""}'}
```

## Implementation Notes

1. **Batch Writing**: Uses DynamoDB BatchWriteItem with 25 items per batch (AWS limit)
2. **Retry Logic**: Implements exponential backoff for unprocessed items (max 3 retries)
3. **Timestamp Ordering**: Increments timestamp by 1ms for each name to maintain insertion order
4. **CORS Support**: Includes CORS headers for API Gateway integration
5. **Educational Comments**: Code includes detailed comments for learning purposes
