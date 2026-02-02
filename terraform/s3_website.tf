# S3 + CloudFront Static Website Hosting for Frontend
# This file configures S3 and CloudFront to host the frontend application
# CloudFront provides HTTPS and better performance than S3 website hosting

# S3 Bucket for Website Hosting (Private)
resource "aws_s3_bucket" "website" {
  bucket = "${var.environment}-${var.project_name}-website"

  tags = merge(
    local.common_tags,
    {
      Name        = "${var.environment}-${var.project_name}-website"
      Description = "Static website hosting for spin wheel contest frontend"
    }
  )
}

# Keep S3 bucket private (CloudFront will access it)
resource "aws_s3_bucket_public_access_block" "website" {
  bucket = aws_s3_bucket.website.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# CloudFront Origin Access Identity
# This allows CloudFront to access the private S3 bucket
resource "aws_cloudfront_origin_access_identity" "website" {
  comment = "OAI for ${var.environment}-${var.project_name}-website"
}

# S3 Bucket Policy - Allow CloudFront to read objects
resource "aws_s3_bucket_policy" "website" {
  bucket = aws_s3_bucket.website.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCloudFrontAccess"
        Effect = "Allow"
        Principal = {
          AWS = aws_cloudfront_origin_access_identity.website.iam_arn
        }
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.website.arn}/*"
      }
    ]
  })
}

# CloudFront Distribution
resource "aws_cloudfront_distribution" "website" {
  enabled             = true
  is_ipv6_enabled     = true
  default_root_object = "index.html"
  comment             = "${var.environment}-${var.project_name} website"

  origin {
    domain_name = aws_s3_bucket.website.bucket_regional_domain_name
    origin_id   = "S3-${aws_s3_bucket.website.id}"

    s3_origin_config {
      origin_access_identity = aws_cloudfront_origin_access_identity.website.cloudfront_access_identity_path
    }
  }

  default_cache_behavior {
    allowed_methods  = ["GET", "HEAD", "OPTIONS"]
    cached_methods   = ["GET", "HEAD"]
    target_origin_id = "S3-${aws_s3_bucket.website.id}"

    forwarded_values {
      query_string = false

      cookies {
        forward = "none"
      }
    }

    viewer_protocol_policy = "redirect-to-https"
    min_ttl                = 0
    default_ttl            = 300
    max_ttl                = 3600
    compress               = true
  }

  # Custom error response for SPA routing
  custom_error_response {
    error_code         = 404
    response_code      = 200
    response_page_path = "/index.html"
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }

  tags = merge(
    local.common_tags,
    {
      Name        = "${var.environment}-${var.project_name}-website-cdn"
      Description = "CloudFront distribution for spin wheel contest frontend"
    }
  )
}

# Outputs
output "website_url" {
  description = "URL of the CloudFront-hosted website (HTTPS)"
  value       = "https://${aws_cloudfront_distribution.website.domain_name}"
}

output "website_bucket_name" {
  description = "Name of the S3 bucket hosting the website"
  value       = aws_s3_bucket.website.bucket
}

output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID (for cache invalidation)"
  value       = aws_cloudfront_distribution.website.id
}
