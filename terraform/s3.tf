# S3 Bucket Configuration for CSV Uploads
# This file defines the S3 bucket used for temporary CSV file storage
# The bucket includes a lifecycle policy to automatically delete files after 1 day

# S3 Bucket Resource
# This bucket stores CSV files temporarily during the upload process
# Key Design Decisions:
# - Lifecycle policy: Automatically deletes files after 1 day to minimize storage costs
# - Private access: Bucket is not publicly accessible for security
# - Versioning: Disabled (not needed for temporary files)
resource "aws_s3_bucket" "csv_uploads" {
  # Bucket name must be globally unique across all AWS accounts
  # Includes environment and project name for uniqueness
  bucket = "${var.environment}-${var.project_name}-csv-uploads"

  # Tags for resource organization and cost tracking
  tags = merge(
    local.common_tags,
    {
      Name        = "${var.environment}-${var.project_name}-csv-uploads"
      Description = "Temporary storage for CSV file uploads"
    }
  )
}

# S3 Bucket Public Access Block
# This configuration ensures the bucket is not publicly accessible
# All four settings are enabled to prevent accidental public exposure
resource "aws_s3_bucket_public_access_block" "csv_uploads" {
  bucket = aws_s3_bucket.csv_uploads.id

  # Block public ACLs
  # Prevents setting ACLs that grant public access to objects
  block_public_acls = true

  # Block public bucket policies
  # Prevents adding bucket policies that grant public access
  block_public_policy = true

  # Ignore public ACLs
  # Ignores all public ACLs on this bucket and objects
  ignore_public_acls = true

  # Restrict public buckets
  # Restricts access to bucket with public policies to only AWS services and authorized users
  restrict_public_buckets = true
}

# S3 Bucket Lifecycle Configuration
# This configuration automatically deletes CSV files after 1 day
# Helps minimize storage costs by removing temporary files
resource "aws_s3_bucket_lifecycle_configuration" "csv_uploads" {
  bucket = aws_s3_bucket.csv_uploads.id

  # Lifecycle rule to delete files after 1 day
  rule {
    id     = "delete-csv-files-after-1-day"
    status = "Enabled"

    # Apply to all objects in the bucket
    filter {}

    # Expiration configuration
    # Files are automatically deleted 1 day after creation
    expiration {
      days = 1
    }
  }
}

# S3 Bucket Server-Side Encryption
# Enables encryption at rest for all objects in the bucket
# Uses AWS-managed keys (SSE-S3) for automatic encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "csv_uploads" {
  bucket = aws_s3_bucket.csv_uploads.id

  rule {
    apply_server_side_encryption_by_default {
      # SSE-S3: Server-side encryption with Amazon S3-managed keys
      # This is the simplest and most cost-effective encryption option
      sse_algorithm = "AES256"
    }
  }
}

# S3 Bucket Versioning Configuration
# Versioning is disabled for this bucket since we don't need version history
# CSV files are temporary and deleted after 1 day
resource "aws_s3_bucket_versioning" "csv_uploads" {
  bucket = aws_s3_bucket.csv_uploads.id

  versioning_configuration {
    status = "Disabled"
  }
}
