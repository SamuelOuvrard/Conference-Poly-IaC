# Terraform Outputs Example

After running `terraform apply`, you will see outputs similar to the following:

## Example Output

```
Outputs:

api_gateway_url = "https://abc123xyz.execute-api.us-east-1.amazonaws.com"
dynamodb_table_name = "dev-contest-spin-wheel-names"
environment = "dev"
region = "us-east-1"
s3_bucket_name = "dev-spin-wheel-contest-csv-uploads"
```

## Using the Outputs

### API Gateway URL
Use this URL in your frontend `config.js` file:

```javascript
const API_BASE_URL = "https://abc123xyz.execute-api.us-east-1.amazonaws.com";
```

The API endpoints will be:
- `POST ${API_BASE_URL}/names` - Add a new name
- `GET ${API_BASE_URL}/names` - List all names
- `DELETE ${API_BASE_URL}/names/{id}` - Delete a name by ID
- `POST ${API_BASE_URL}/upload-csv` - Upload CSV file

### DynamoDB Table Name
This is the name of the DynamoDB table storing participant names. You can use this to:
- Query the table directly using AWS CLI
- View the table in the AWS Console
- Configure monitoring and alarms

### S3 Bucket Name
This is the name of the S3 bucket for temporary CSV storage. The bucket has a lifecycle policy that automatically deletes files after 1 day.

### Environment
The deployment environment (dev, test, or prod). This helps identify which environment you're working with.

### Region
The AWS region where all resources are deployed. Useful for accessing resources in the AWS Console.

## Retrieving Outputs After Deployment

To view outputs after deployment:

```bash
terraform -chdir=terraform output
```

To get a specific output value:

```bash
terraform -chdir=terraform output api_gateway_url
```

To get output in JSON format:

```bash
terraform -chdir=terraform output -json
```
