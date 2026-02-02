# Spin Wheel Contest Application

A serverless contest application deployed to AWS using Terraform Infrastructure as Code. This application enables users to manage contest participants through a web interface, upload names via CSV files, and conduct random selection through an animated spin wheel.

## 🎯 Features

- **Name Management**: Add, delete, and view participant names through a clean web interface
- **CSV Bulk Upload**: Upload multiple participants at once using CSV files
- **Animated Spin Wheel**: Randomly select winners with a smooth, engaging animation
- **Serverless Architecture**: Built on AWS Lambda, DynamoDB, and API Gateway for minimal costs
- **Infrastructure as Code**: Complete Terraform configuration for reproducible deployments
- **Responsive Design**: Works seamlessly on desktop, tablet, and mobile devices

## 🏗️ Architecture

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
```

### Components

- **Frontend**: Single-page web application (HTML/CSS/JavaScript)
- **API Gateway**: HTTP API providing RESTful endpoints
- **Lambda Functions**: 4 Python functions handling business logic
  - `add-name`: Add a new participant
  - `delete-name`: Remove a participant
  - `list-names`: List all participants
  - `upload-csv`: Bulk upload participants from CSV
- **DynamoDB**: NoSQL database storing participant information
- **S3**: Temporary storage for CSV files (with 1-day lifecycle policy)

## 📋 Prerequisites

Before you begin, ensure you have the following installed:

1. **Terraform** (v1.0 or later)
   ```bash
   # Install Terraform
   # macOS
   brew install terraform
   
   # Linux
   wget https://releases.hashicorp.com/terraform/1.6.0/terraform_1.6.0_linux_amd64.zip
   unzip terraform_1.6.0_linux_amd64.zip
   sudo mv terraform /usr/local/bin/
   
   # Verify installation
   terraform --version
   ```

2. **AWS CLI** (v2 or later)
   ```bash
   # Install AWS CLI
   # macOS
   brew install awscli
   
   # Linux
   curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
   unzip awscliv2.zip
   sudo ./aws/install
   
   # Verify installation
   aws --version
   ```

3. **AWS Account** with appropriate permissions
   - IAM permissions to create Lambda functions, DynamoDB tables, API Gateway, S3 buckets, and IAM roles

4. **AWS Credentials** configured
   ```bash
   aws configure
   # Enter your AWS Access Key ID
   # Enter your AWS Secret Access Key
   # Enter your default region (e.g., us-east-1)
   # Enter your default output format (e.g., json)
   ```

## 🚀 Deployment Instructions

### Step 1: Clone or Download the Repository

```bash
# If using git
git clone <repository-url>
cd terraform-spin-wheel-contest

# Or download and extract the ZIP file
```

### Step 2: Initialize Terraform

```bash
cd terraform
terraform init
```

This command downloads the necessary Terraform providers (AWS) and initializes the backend.

### Step 3: Review the Terraform Plan

```bash
terraform plan -var="environment=dev"
```

This command shows you what resources Terraform will create. Review the output to ensure everything looks correct.

**Optional**: Customize variables
```bash
# Create a terraform.tfvars file
cat > terraform.tfvars <<EOF
environment = "dev"
aws_region = "us-east-1"
project_name = "spin-wheel-contest"
EOF

# Then run plan without -var flag
terraform plan
```

### Step 4: Deploy the Infrastructure

```bash
terraform apply -var="environment=dev"
```

Type `yes` when prompted to confirm the deployment. This process typically takes 2-3 minutes.

### Step 5: Capture the API Gateway URL

After deployment completes, Terraform will output the API Gateway URL:

```bash
# View outputs
terraform output

# Or get specific output
terraform output api_gateway_url
```

Copy the API Gateway URL (it will look like: `https://xxxxxxxxxx.execute-api.us-east-1.amazonaws.com`)

### Step 6: Configure the Frontend

1. Open `frontend/config.js` in a text editor
2. Replace the placeholder URL with your actual API Gateway URL:
   ```javascript
   apiBaseUrl: 'https://your-actual-api-gateway-url.execute-api.us-east-1.amazonaws.com',
   ```
3. Save the file

### Step 7: Deploy and Open the Frontend

**Option A: Deploy to S3 (Recommended)**

Use the automated deployment script:

```bash
# macOS/Linux
./scripts/deploy-frontend.sh

# Windows PowerShell
.\scripts\deploy-frontend.ps1
```

This script will:
- Automatically update `frontend/config.js` with your API URL
- Upload all frontend files to S3
- Display the website URL

Then open the displayed URL in your browser.

**Option B: Run Locally with Python HTTP Server**

```bash
# First, manually update frontend/config.js with your API URL
cd frontend
python3 -m http.server 8000

# Then open http://localhost:8000 in your browser
```

**Note**: Opening `index.html` directly as a file (`file://`) will cause CORS errors. Always use one of the options above.

## 📖 API Documentation

### Base URL

```
https://{api-id}.execute-api.{region}.amazonaws.com
```

### Endpoints

#### 1. Add Name

Add a new participant to the contest.

**Request:**
```http
POST /names
Content-Type: application/json

{
  "name": "Alice Johnson"
}
```

**Response:**
```json
{
  "id": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
  "timestamp": 1704067200000,
  "name": "Alice Johnson"
}
```

**Status Codes:**
- `200`: Success
- `400`: Invalid input (empty name)
- `500`: Server error

#### 2. Delete Name

Remove a participant from the contest.

**Request:**
```http
DELETE /names/{id}
```

**Response:**
```json
{
  "message": "Name deleted successfully"
}
```

**Status Codes:**
- `200`: Success
- `404`: Name not found
- `500`: Server error

#### 3. List Names

Retrieve all participants.

**Request:**
```http
GET /names
```

**Response:**
```json
[
  {
    "id": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
    "timestamp": 1704067200000,
    "name": "Alice Johnson"
  },
  {
    "id": "b2c3d4e5-f6a7-8901-bcde-f12345678901",
    "timestamp": 1704067201000,
    "name": "Bob Smith"
  }
]
```

**Status Codes:**
- `200`: Success
- `500`: Server error

#### 4. Upload CSV

Bulk upload participants from a CSV file.

**Request:**
```http
POST /upload-csv
Content-Type: application/json

{
  "csv_content": "Name\nAlice Johnson\nBob Smith\nCarol Williams"
}
```

**Response:**
```json
{
  "message": "CSV processed successfully",
  "count": 3
}
```

**Status Codes:**
- `200`: Success
- `400`: Invalid CSV format
- `500`: Server error

## 📄 CSV Format Specification

The CSV file must follow this format:

```csv
Name
Alice Johnson
Bob Smith
Carol Williams
David Brown
Emma Davis
```

**Requirements:**
- First row must be a header with the text "Name"
- Each subsequent row contains one participant name
- Empty rows are automatically skipped
- Maximum 1000 names per CSV file
- Maximum file size: 1MB
- Names are automatically trimmed of leading/trailing whitespace

**Example CSV files:**
- See `sample.csv` in the project root for a working example

## 🧪 Testing the Application

### Manual Testing

1. **Test Add Name:**
   - Enter a name in the input field
   - Click "Add Name"
   - Verify the name appears in the list

2. **Test Delete Name:**
   - Click the "Delete" button next to a name
   - Verify the name is removed from the list

3. **Test CSV Upload:**
   - Click "Choose CSV File" and select `sample.csv`
   - Review the preview
   - Click "Upload CSV"
   - Verify all names are added to the list

4. **Test Spin Wheel:**
   - Ensure you have at least 2 participants
   - Click "SPIN!"
   - Watch the animation
   - Verify a winner is selected and displayed
   - Test both "Remove Winner" and "Keep for Next Spin" options

### Using curl

Test the API endpoints directly:

```bash
# Set your API URL
API_URL="https://your-api-gateway-url.execute-api.us-east-1.amazonaws.com"

# Add a name
curl -X POST "$API_URL/names" \
  -H "Content-Type: application/json" \
  -d '{"name": "Test User"}'

# List all names
curl "$API_URL/names"

# Delete a name (replace {id} with actual ID)
curl -X DELETE "$API_URL/names/{id}"

# Upload CSV
curl -X POST "$API_URL/upload-csv" \
  -H "Content-Type: application/json" \
  -d '{"csv_content": "Name\nAlice\nBob\nCarol"}'
```

## 💰 Cost Considerations

This application is designed to be extremely cost-effective:

### AWS Free Tier (First 12 months)
- **Lambda**: 1M free requests/month + 400,000 GB-seconds compute
- **DynamoDB**: 25 GB storage + 25 read/write capacity units
- **API Gateway**: 1M API calls/month (HTTP API)
- **S3**: 5 GB storage + 20,000 GET requests

### After Free Tier
For typical usage (100 spins/day):
- **Lambda**: ~$0.20/month
- **DynamoDB**: ~$0.25/month (on-demand pricing)
- **API Gateway**: ~$0.10/month
- **S3**: ~$0.02/month
- **Total**: ~$0.57/month

### Cost Optimization Features
- DynamoDB uses PAY_PER_REQUEST billing (no idle costs)
- Lambda functions only run when invoked
- S3 lifecycle policy deletes CSV files after 1 day
- HTTP API Gateway (cheaper than REST API)

## 🧹 Cleanup Instructions

To avoid ongoing charges, destroy all resources when you're done:

### Step 1: Destroy Infrastructure

```bash
cd terraform
terraform destroy -var="environment=dev"
```

Type `yes` when prompted to confirm deletion.

### Step 2: Verify Cleanup

Check the AWS Console to ensure all resources are deleted:

1. **Lambda Functions**: Check that all 4 functions are deleted
2. **DynamoDB Table**: Verify the table is deleted
3. **API Gateway**: Confirm the HTTP API is deleted
4. **S3 Bucket**: Ensure the bucket is deleted (may need manual deletion if not empty)
5. **IAM Roles**: Verify Lambda execution roles are deleted
6. **CloudWatch Logs**: Optionally delete log groups (they persist after Lambda deletion)

### Manual Cleanup (if needed)

If Terraform fails to delete some resources:

```bash
# Delete S3 bucket manually (if not empty)
aws s3 rm s3://your-bucket-name --recursive
aws s3 rb s3://your-bucket-name

# Delete CloudWatch log groups
aws logs delete-log-group --log-group-name /aws/lambda/add-name-dev
aws logs delete-log-group --log-group-name /aws/lambda/delete-name-dev
aws logs delete-log-group --log-group-name /aws/lambda/list-names-dev
aws logs delete-log-group --log-group-name /aws/lambda/upload-csv-dev
```

## 🔧 Troubleshooting

### Issue: API calls fail with CORS errors

**Solution**: Ensure your API Gateway has CORS enabled. Check `terraform/api_gateway.tf` for CORS configuration.

### Issue: Frontend shows "Failed to load participants"

**Possible causes:**
1. API Gateway URL not configured in `frontend/config.js`
2. Lambda functions not deployed correctly
3. DynamoDB table not created

**Solution**: 
- Verify the API URL in `config.js`
- Check Lambda function logs in CloudWatch
- Verify DynamoDB table exists in AWS Console

### Issue: CSV upload fails

**Possible causes:**
1. CSV format is incorrect (missing "Name" header)
2. File is too large (>1MB)
3. Too many names (>1000)

**Solution**:
- Verify CSV format matches the specification
- Check file size and name count
- Review error message in the UI

### Issue: Terraform apply fails

**Possible causes:**
1. AWS credentials not configured
2. Insufficient IAM permissions
3. Resource name conflicts

**Solution**:
- Run `aws configure` to set up credentials
- Ensure your IAM user has necessary permissions
- Try a different environment name: `terraform apply -var="environment=test"`

### Issue: Spin wheel doesn't display names

**Possible causes:**
1. No participants added yet
2. JavaScript error in browser console

**Solution**:
- Add at least one participant
- Open browser developer console (F12) and check for errors
- Refresh the page

## 📚 Educational Notes

This project demonstrates several important cloud computing and software engineering concepts:

### Infrastructure as Code (IaC)
- All AWS resources are defined in Terraform configuration files
- Infrastructure is version-controlled and reproducible
- Changes can be reviewed before deployment

### Serverless Architecture
- No servers to manage or patch
- Automatic scaling based on demand
- Pay only for actual usage

### RESTful API Design
- Clear, resource-based endpoints
- Standard HTTP methods (GET, POST, DELETE)
- JSON request/response format

### NoSQL Database Design
- DynamoDB provides fast, scalable storage
- Simple key-value structure for participant data
- On-demand billing for cost efficiency

### Frontend Best Practices
- Responsive design for all screen sizes
- Accessibility features (ARIA labels, keyboard navigation)
- Error handling and user feedback
- Client-side validation before API calls

## 🤝 Contributing

This is an educational project. Feel free to:
- Modify the code for learning purposes
- Add new features (e.g., winner history, multiple contests)
- Improve the UI/UX
- Optimize the infrastructure

## 📝 License

This project is provided as-is for educational purposes.

## 🙋 Support

For issues or questions:
1. Check the Troubleshooting section above
2. Review AWS CloudWatch logs for Lambda errors
3. Verify Terraform state and outputs
4. Check browser console for frontend errors

## 🎓 Learning Resources

- [Terraform Documentation](https://www.terraform.io/docs)
- [AWS Lambda Documentation](https://docs.aws.amazon.com/lambda/)
- [DynamoDB Documentation](https://docs.aws.amazon.com/dynamodb/)
- [API Gateway Documentation](https://docs.aws.amazon.com/apigateway/)
- [AWS Free Tier](https://aws.amazon.com/free/)

---

**Built with ❤️ using AWS, Terraform, and vanilla JavaScript**
