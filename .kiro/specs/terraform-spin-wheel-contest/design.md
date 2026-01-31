# Design Document: Terraform-Deployed Spin Wheel Contest Application

## Overview

This design describes a serverless contest application deployed to AWS using Terraform Infrastructure as Code. The system consists of three main layers:

1. **Infrastructure Layer**: Terraform configurations that provision AWS resources (DynamoDB, Lambda, API Gateway, S3)
2. **Backend Layer**: Python Lambda functions providing RESTful API endpoints for name management and CSV processing
3. **Frontend Layer**: Single-page web application with name management interface and animated spin wheel

The architecture follows serverless best practices with pay-per-use pricing, automatic scaling, and minimal operational overhead. All infrastructure is defined as code for reproducibility and version control.

## Architecture

### High-Level Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                         User Browser                             │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  Frontend (HTML/CSS/JavaScript)                          │  │
│  │  - Name Management UI                                    │  │
│  │  - CSV Upload Interface                                  │  │
│  │  - Animated Spin Wheel                                   │  │
│  └──────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
                              │
                              │ HTTPS
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                    AWS API Gateway (HTTP API)                    │
│  Routes:                                                         │
│  - POST   /names         → add-name Lambda                      │
│  - DELETE /names/{id}    → delete-name Lambda                   │
│  - GET    /names         → list-names Lambda                    │
│  - POST   /upload-csv    → upload-csv Lambda                    │
└─────────────────────────────────────────────────────────────────┘
                              │
                              │
        ┌─────────────────────┼─────────────────────┐
        │                     │                     │
        ▼                     ▼                     ▼
┌──────────────┐    ┌──────────────┐    ┌──────────────┐
│  add-name    │    │ delete-name  │    │  list-names  │
│   Lambda     │    │   Lambda     │    │   Lambda     │
└──────────────┘    └──────────────┘    └──────────────┘
        │                     │                     │
        └─────────────────────┼─────────────────────┘
                              │
                              ▼
                    ┌──────────────────┐
                    │   DynamoDB       │
                    │   Table:         │
                    │   contest-spin-  │
                    │   wheel-names    │
                    └──────────────────┘

┌──────────────┐           ┌──────────────────┐
│ upload-csv   │──────────▶│   S3 Bucket      │
│   Lambda     │           │   (CSV Storage)  │
└──────────────┘           └──────────────────┘
        │                           │
        │                           │ Lifecycle: 1 day
        └───────────────────────────┘
```

### Infrastructure Components

**Terraform Modules**:
- `main.tf`: Primary resource definitions
- `variables.tf`: Configurable parameters (environment, region, etc.)
- `outputs.tf`: Exported values (API Gateway URL)
- `iam.tf`: IAM roles and policies
- `lambda.tf`: Lambda function resources
- `api_gateway.tf`: API Gateway configuration
- `dynamodb.tf`: DynamoDB table definition
- `s3.tf`: S3 bucket for CSV storage

**AWS Resources**:
- 1 DynamoDB table (PAY_PER_REQUEST)
- 4 Lambda functions (Python 3.11)
- 1 HTTP API Gateway
- 1 S3 bucket with lifecycle policy
- IAM roles and policies for Lambda execution
- CloudWatch Log Groups for Lambda logging

### Data Flow

**Add Name Flow**:
1. User enters name in web interface
2. Frontend sends POST request to API Gateway `/names`
3. API Gateway invokes `add-name` Lambda
4. Lambda generates UUID, creates timestamp, inserts to DynamoDB
5. Lambda returns success response with created record
6. Frontend refreshes name list

**Delete Name Flow**:
1. User clicks delete button next to a name
2. Frontend sends DELETE request to API Gateway `/names/{id}`
3. API Gateway invokes `delete-name` Lambda
4. Lambda deletes record from DynamoDB by ID
5. Lambda returns success response
6. Frontend removes name from displayed list

**List Names Flow**:
1. Frontend sends GET request to API Gateway `/names`
2. API Gateway invokes `list-names` Lambda
3. Lambda scans DynamoDB table for all records
4. Lambda returns array of name records
5. Frontend displays names in management interface and spin wheel

**CSV Upload Flow**:
1. User selects CSV file in web interface
2. Frontend reads file and previews content
3. Frontend sends POST request to API Gateway `/upload-csv` with CSV data
4. API Gateway invokes `upload-csv` Lambda
5. Lambda validates CSV format (single column with header)
6. Lambda generates UUIDs for each name and batch writes to DynamoDB
7. Lambda returns success response with count of inserted names
8. Frontend refreshes name list

**Spin Wheel Flow**:
1. Frontend loads all names from API
2. User clicks spin button
3. Frontend animates wheel rotation (CSS/JavaScript)
4. Frontend randomly selects winner from name array
5. Frontend displays winner with visual highlighting
6. User chooses to delete winner or keep for next spin

## Components and Interfaces

### Terraform Configuration

**Variables** (`variables.tf`):
```hcl
variable "environment" {
  description = "Environment name (dev, test, prod)"
  type        = string
  default     = "dev"
}

variable "aws_region" {
  description = "AWS region for resource deployment"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name for resource tagging"
  type        = string
  default     = "spin-wheel-contest"
}
```

**Outputs** (`outputs.tf`):
```hcl
output "api_gateway_url" {
  description = "Base URL for API Gateway endpoints"
  value       = aws_apigatewayv2_api.main.api_endpoint
}

output "dynamodb_table_name" {
  description = "Name of the DynamoDB table"
  value       = aws_dynamodb_table.names.name
}

output "s3_bucket_name" {
  description = "Name of the S3 bucket for CSV uploads"
  value       = aws_s3_bucket.csv_uploads.bucket
}
```

### DynamoDB Schema

**Table**: `contest-spin-wheel-names`

**Attributes**:
- `id` (String, Partition Key): UUID v4 identifier
- `timestamp` (Number, Sort Key): Unix timestamp in milliseconds
- `name` (String): Participant name

**Indexes**: None (simple table with scan operations)

**Capacity**: PAY_PER_REQUEST (on-demand billing)

**Example Record**:
```json
{
  "id": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
  "timestamp": 1704067200000,
  "name": "Alice Johnson"
}
```

### Lambda Functions

#### 1. add-name Lambda

**Runtime**: Python 3.11

**Handler**: `lambda_function.lambda_handler`

**Environment Variables**:
- `TABLE_NAME`: DynamoDB table name

**IAM Permissions**:
- `dynamodb:PutItem` on contest-spin-wheel-names table
- `logs:CreateLogGroup`, `logs:CreateLogStream`, `logs:PutLogEvents`

**Input** (API Gateway event):
```json
{
  "body": "{\"name\": \"Alice Johnson\"}"
}
```

**Output**:
```json
{
  "statusCode": 200,
  "headers": {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*"
  },
  "body": "{\"id\": \"uuid\", \"timestamp\": 1704067200000, \"name\": \"Alice Johnson\"}"
}
```

**Logic**:
1. Parse request body to extract name
2. Validate name is non-empty string
3. Generate UUID v4 for id
4. Get current timestamp in milliseconds
5. Put item to DynamoDB
6. Return created record

#### 2. delete-name Lambda

**Runtime**: Python 3.11

**Handler**: `lambda_function.lambda_handler`

**Environment Variables**:
- `TABLE_NAME`: DynamoDB table name

**IAM Permissions**:
- `dynamodb:DeleteItem` on contest-spin-wheel-names table
- `logs:CreateLogGroup`, `logs:CreateLogStream`, `logs:PutLogEvents`

**Input** (API Gateway event):
```json
{
  "pathParameters": {
    "id": "a1b2c3d4-e5f6-7890-abcd-ef1234567890"
  }
}
```

**Output**:
```json
{
  "statusCode": 200,
  "headers": {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*"
  },
  "body": "{\"message\": \"Name deleted successfully\"}"
}
```

**Logic**:
1. Extract id from path parameters
2. Validate id is present
3. Delete item from DynamoDB by id (partition key only, requires scan to find timestamp)
4. Return success message

#### 3. list-names Lambda

**Runtime**: Python 3.11

**Handler**: `lambda_function.lambda_handler`

**Environment Variables**:
- `TABLE_NAME`: DynamoDB table name

**IAM Permissions**:
- `dynamodb:Scan` on contest-spin-wheel-names table
- `logs:CreateLogGroup`, `logs:CreateLogStream`, `logs:PutLogEvents`

**Input** (API Gateway event):
```json
{}
```

**Output**:
```json
{
  "statusCode": 200,
  "headers": {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*"
  },
  "body": "[{\"id\": \"uuid1\", \"timestamp\": 1704067200000, \"name\": \"Alice\"}, ...]"
}
```

**Logic**:
1. Scan DynamoDB table for all items
2. Sort results by timestamp (descending)
3. Return array of name records

#### 4. upload-csv Lambda

**Runtime**: Python 3.11

**Handler**: `lambda_function.lambda_handler`

**Environment Variables**:
- `TABLE_NAME`: DynamoDB table name

**IAM Permissions**:
- `dynamodb:BatchWriteItem` on contest-spin-wheel-names table
- `logs:CreateLogGroup`, `logs:CreateLogStream`, `logs:PutLogEvents`

**Input** (API Gateway event):
```json
{
  "body": "{\"csv_content\": \"Name\\nAlice Johnson\\nBob Smith\\n\"}"
}
```

**Output**:
```json
{
  "statusCode": 200,
  "headers": {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*"
  },
  "body": "{\"message\": \"CSV processed successfully\", \"count\": 2}"
}
```

**Logic**:
1. Parse request body to extract CSV content
2. Validate CSV format (check for header row "Name")
3. Parse CSV rows (skip header)
4. For each name:
   - Generate UUID v4
   - Get current timestamp
   - Create DynamoDB item
5. Batch write items to DynamoDB (25 items per batch)
6. Return success message with count

### API Gateway Configuration

**API Type**: HTTP API (lower cost than REST API)

**CORS Configuration**:
- Allow Origins: `*`
- Allow Methods: `GET, POST, DELETE, OPTIONS`
- Allow Headers: `Content-Type`

**Routes**:

| Method | Path | Integration | Description |
|--------|------|-------------|-------------|
| POST | /names | add-name Lambda | Add a new name |
| DELETE | /names/{id} | delete-name Lambda | Delete a name by ID |
| GET | /names | list-names Lambda | List all names |
| POST | /upload-csv | upload-csv Lambda | Upload CSV file |

**Integration Type**: Lambda Proxy Integration (passes full request to Lambda)

### Frontend Application

**Technology**: HTML5, CSS3, Vanilla JavaScript (ES6+)

**File Structure**:
```
frontend/
├── index.html          # Main HTML structure
├── styles.css          # Styling and animations
├── app.js              # Application logic
└── config.js           # API endpoint configuration
```

**Components**:

1. **Name Management Section**:
   - Input field for adding names
   - Submit button
   - List of current names with delete buttons
   - Loading spinner during API calls

2. **CSV Upload Section**:
   - File input (accept=".csv")
   - Preview area showing parsed names
   - Upload button
   - Validation error display

3. **Spin Wheel Section**:
   - Canvas or SVG-based wheel visualization
   - Spin button
   - Winner display area
   - Options after win (delete winner / keep winner)

**State Management**:
```javascript
const appState = {
  names: [],           // Array of name objects from API
  isLoading: false,    // Loading state for API calls
  apiBaseUrl: '',      // Configured from config.js
  selectedWinner: null // Current winner after spin
};
```

**API Client Functions**:
```javascript
async function addName(name) {
  // POST to /names
}

async function deleteName(id) {
  // DELETE to /names/{id}
}

async function listNames() {
  // GET from /names
}

async function uploadCSV(csvContent) {
  // POST to /upload-csv
}
```

**Spin Wheel Logic**:
```javascript
function spinWheel() {
  // 1. Get all names from state
  // 2. Calculate random rotation (multiple full rotations + random offset)
  // 3. Animate wheel rotation using CSS transform
  // 4. After animation completes, select winner based on final position
  // 5. Display winner with highlighting
  // 6. Show options to delete or keep winner
}
```

## Data Models

### Name Record

**Structure**:
```typescript
interface NameRecord {
  id: string;        // UUID v4
  timestamp: number; // Unix timestamp in milliseconds
  name: string;      // Participant name (1-100 characters)
}
```

**Validation Rules**:
- `id`: Must be valid UUID v4 format
- `timestamp`: Must be positive integer
- `name`: Must be non-empty string, trimmed, max 100 characters

**Example**:
```json
{
  "id": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
  "timestamp": 1704067200000,
  "name": "Alice Johnson"
}
```

### CSV Format

**Structure**:
```
Name
Alice Johnson
Bob Smith
Carol Williams
```

**Validation Rules**:
- First row must be header with text "Name"
- Subsequent rows contain one name per row
- Empty rows are skipped
- Names are trimmed of whitespace
- Maximum 1000 names per CSV file

### API Request/Response Models

**Add Name Request**:
```json
{
  "name": "Alice Johnson"
}
```

**Add Name Response**:
```json
{
  "id": "uuid",
  "timestamp": 1704067200000,
  "name": "Alice Johnson"
}
```

**List Names Response**:
```json
[
  {
    "id": "uuid1",
    "timestamp": 1704067200000,
    "name": "Alice Johnson"
  },
  {
    "id": "uuid2",
    "timestamp": 1704067201000,
    "name": "Bob Smith"
  }
]
```

**Upload CSV Request**:
```json
{
  "csv_content": "Name\nAlice Johnson\nBob Smith\n"
}
```

**Upload CSV Response**:
```json
{
  "message": "CSV processed successfully",
  "count": 2
}
```

**Error Response**:
```json
{
  "error": "Error message describing what went wrong"
}
```


## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system—essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property 1: Add-List Round Trip

*For any* valid name string, after adding the name via the add-name API, the list-names API should return a list containing that name with the same value.

**Validates: Requirements 2.1, 2.3**

**Rationale**: This property ensures that the add and list operations are consistent. Any name that is successfully added must be retrievable through the list operation. This is a round-trip property that validates data persistence.

### Property 2: Delete Removes Name

*For any* name that exists in the database, after deleting that name via the delete-name API, the list-names API should return a list that does not contain that name.

**Validates: Requirements 2.2, 2.3**

**Rationale**: This property ensures that delete operations correctly remove names from the database and that the removal is reflected in subsequent list operations.

### Property 3: CSV Upload Completeness

*For any* valid CSV content containing N names, after uploading the CSV via the upload-csv API, the list-names API should return at least N more names than before the upload, and the returned count should equal N.

**Validates: Requirements 3.1, 3.3, 3.4**

**Rationale**: This property ensures that CSV upload correctly processes all names in the file, inserts them into the database, and returns an accurate count. This validates the entire CSV processing pipeline.

### Property 4: CSV Parsing Correctness

*For any* valid CSV string with header "Name" and N data rows, parsing the CSV should extract exactly N names, and each extracted name should match the corresponding row value (trimmed).

**Validates: Requirements 3.1, 5.2**

**Rationale**: This property ensures that the CSV parser correctly extracts names from CSV content, handling whitespace appropriately. This is fundamental to CSV upload functionality.

### Property 5: Spin Wheel Selection Validity

*For any* non-empty list of names, the spin wheel random selection should always return a name that exists in the input list.

**Validates: Requirements 6.3**

**Rationale**: This property ensures that the random selection algorithm only selects from the available names and never returns an invalid or non-existent name.

### Property 6: Unique ID Generation

*For any* two names added to the system (either individually or via CSV), the generated IDs should be unique (no collisions).

**Validates: Requirements 2.1, 3.3**

**Rationale**: This property ensures that the UUID generation produces unique identifiers, which is critical for the delete operation and data integrity.

### Property 7: Empty Name Rejection

*For any* string that is empty or contains only whitespace, attempting to add it via the add-name API should result in an error response (4xx status code) and the name should not appear in the database.

**Validates: Requirements 2.1**

**Rationale**: This property ensures input validation rejects invalid names, preventing corrupt data from entering the system.

## Error Handling

### Lambda Function Error Handling

**Error Categories**:

1. **Client Errors (4xx)**:
   - Invalid input (empty name, malformed JSON)
   - Invalid CSV format
   - Missing required parameters
   - Resource not found (delete non-existent ID)

2. **Server Errors (5xx)**:
   - DynamoDB operation failures
   - Unexpected exceptions
   - Timeout errors

**Error Response Format**:
```json
{
  "error": "Descriptive error message",
  "statusCode": 400
}
```

**Logging Strategy**:
- All errors logged to CloudWatch Logs with full stack traces
- Include request context (request ID, timestamp, input parameters)
- Log levels: ERROR for failures, INFO for successful operations, DEBUG for detailed tracing

**Error Handling Patterns**:

```python
try:
    # DynamoDB operation
    response = table.put_item(Item=item)
    return {
        'statusCode': 200,
        'body': json.dumps(response)
    }
except ClientError as e:
    logger.error(f"DynamoDB error: {e.response['Error']['Message']}")
    return {
        'statusCode': 500,
        'body': json.dumps({'error': 'Database operation failed'})
    }
except Exception as e:
    logger.error(f"Unexpected error: {str(e)}")
    return {
        'statusCode': 500,
        'body': json.dumps({'error': 'Internal server error'})
    }
```

### Frontend Error Handling

**Error Display**:
- Toast notifications for transient errors
- Inline error messages for form validation
- Error boundary for unexpected React errors (if using React)

**Retry Logic**:
- Automatic retry for network failures (max 3 attempts)
- Exponential backoff for rate limiting
- User-initiated retry button for failed operations

**Validation**:
- Client-side validation before API calls
- Validate name length (1-100 characters)
- Validate CSV format before upload
- Validate file size (max 1MB)

### DynamoDB Error Handling

**Common Errors**:
- `ProvisionedThroughputExceededException`: Should not occur with PAY_PER_REQUEST
- `ResourceNotFoundException`: Table doesn't exist (infrastructure issue)
- `ValidationException`: Invalid item structure
- `ConditionalCheckFailedException`: Conditional write failed

**Handling Strategy**:
- Catch all DynamoDB exceptions
- Log full error details
- Return user-friendly error messages
- Don't expose internal error details to clients

## Testing Strategy

### Dual Testing Approach

This system requires both unit tests and property-based tests for comprehensive coverage:

**Unit Tests**: Verify specific examples, edge cases, and error conditions
- Test specific valid names (e.g., "Alice Johnson", "Bob Smith")
- Test edge cases (empty string, very long names, special characters)
- Test error conditions (missing parameters, invalid JSON)
- Test integration points (API Gateway to Lambda, Lambda to DynamoDB)

**Property Tests**: Verify universal properties across all inputs
- Test properties with randomly generated names (100+ iterations)
- Test CSV files with varying sizes and content
- Test concurrent operations
- Validate invariants hold across all scenarios

### Property-Based Testing Configuration

**Testing Library**: Use `hypothesis` for Python Lambda functions, `fast-check` for JavaScript frontend

**Test Configuration**:
- Minimum 100 iterations per property test
- Each test tagged with feature name and property number
- Tag format: `# Feature: terraform-spin-wheel-contest, Property N: [property text]`

**Example Property Test Structure** (Python):
```python
from hypothesis import given, strategies as st

@given(st.text(min_size=1, max_size=100))
def test_add_list_round_trip(name):
    """
    Feature: terraform-spin-wheel-contest, Property 1: Add-List Round Trip
    For any valid name string, after adding the name via the add-name API,
    the list-names API should return a list containing that name.
    """
    # Add name
    add_response = add_name(name.strip())
    assert add_response['statusCode'] == 200
    
    # List names
    list_response = list_names()
    names = json.loads(list_response['body'])
    
    # Verify name is in list
    assert any(n['name'] == name.strip() for n in names)
```

### Unit Testing Strategy

**Lambda Function Tests**:
- Test each Lambda function independently
- Mock DynamoDB calls using `moto` library
- Test happy path and error scenarios
- Verify response format and status codes

**Frontend Tests**:
- Test API client functions
- Test CSV parsing logic
- Test spin wheel selection algorithm
- Test UI state management

**Integration Tests**:
- Test full API flows (add → list → delete)
- Test CSV upload end-to-end
- Test error propagation from backend to frontend

### Test Coverage Goals

- Lambda functions: 90%+ code coverage
- Frontend logic: 80%+ code coverage
- All correctness properties: 100% implemented as property tests
- All error scenarios: Covered by unit tests

### Testing Infrastructure

**Local Testing**:
- Use LocalStack for local AWS service emulation
- Mock DynamoDB with `moto` library
- Use Jest or Vitest for frontend testing

**CI/CD Testing**:
- Run all tests on every commit
- Deploy to test environment after tests pass
- Run integration tests against test environment

## Deployment Strategy

### Prerequisites

1. AWS CLI configured with appropriate credentials
2. Terraform installed (version 1.0+)
3. Python 3.11 installed for local Lambda testing
4. Node.js (if using build tools for frontend)

### Deployment Steps

1. **Initialize Terraform**:
   ```bash
   cd terraform
   terraform init
   ```

2. **Review Plan**:
   ```bash
   terraform plan -var="environment=dev"
   ```

3. **Apply Configuration**:
   ```bash
   terraform apply -var="environment=dev"
   ```

4. **Capture Outputs**:
   ```bash
   terraform output api_gateway_url
   ```

5. **Configure Frontend**:
   - Update `config.js` with API Gateway URL
   - Deploy frontend files to S3 (if using CloudFront)

6. **Verify Deployment**:
   - Test API endpoints using curl or Postman
   - Open frontend in browser and test functionality

### Environment Management

**Environments**:
- `dev`: Development environment for testing
- `test`: Staging environment for pre-production validation
- `prod`: Production environment for live use

**Environment Variables**:
- Set via Terraform variables
- Each environment has isolated resources
- Use workspace or separate state files

### Cleanup

**Destroy Infrastructure**:
```bash
terraform destroy -var="environment=dev"
```

**Verify Cleanup**:
- Check AWS console for remaining resources
- Verify S3 buckets are empty before deletion
- Check CloudWatch logs are deleted

## Security Considerations

### API Security

- CORS enabled for all origins (suitable for demo, restrict in production)
- No authentication required (suitable for demo, add API keys or Cognito in production)
- Input validation on all Lambda functions
- SQL injection not applicable (NoSQL database)

### Data Security

- DynamoDB encryption at rest (enabled by default)
- Data in transit encrypted via HTTPS
- No sensitive data stored (only participant names)
- S3 bucket not publicly accessible

### IAM Security

- Principle of least privilege for Lambda execution roles
- Separate roles for each Lambda function
- No wildcard permissions
- CloudWatch Logs permissions scoped to specific log groups

### Frontend Security

- No sensitive data in client-side code
- API endpoint configurable (not hardcoded)
- Input sanitization before API calls
- XSS protection via proper escaping

## Performance Considerations

### Lambda Performance

- Cold start: ~1-2 seconds for Python 3.11
- Warm execution: <100ms for simple operations
- Memory: 128MB sufficient for all functions
- Timeout: 30 seconds (more than adequate)

### DynamoDB Performance

- PAY_PER_REQUEST: Automatic scaling
- Single-digit millisecond latency
- Scan operations: O(n) complexity, acceptable for small datasets
- Consider pagination for large datasets (>1000 names)

### Frontend Performance

- Minimize API calls (cache name list)
- Lazy load spin wheel animation
- Optimize CSV parsing for large files
- Use Web Workers for heavy computation

### Optimization Opportunities

- Add DynamoDB caching with ElastiCache (if needed)
- Use CloudFront for frontend caching
- Implement pagination for large name lists
- Add batch operations for bulk deletes

## Monitoring and Observability

### CloudWatch Metrics

- Lambda invocation count
- Lambda error rate
- Lambda duration
- DynamoDB read/write capacity
- API Gateway request count
- API Gateway 4xx/5xx errors

### CloudWatch Logs

- All Lambda function logs
- API Gateway access logs
- Error logs with stack traces
- Request/response logging (for debugging)

### Alarms

- Lambda error rate > 5%
- API Gateway 5xx rate > 1%
- Lambda duration > 10 seconds
- DynamoDB throttling events

### Dashboards

- Create CloudWatch dashboard showing:
  - Request volume over time
  - Error rates
  - Lambda performance metrics
  - DynamoDB performance metrics
