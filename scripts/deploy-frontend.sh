#!/bin/bash

# Deploy Frontend to S3 Script
# This script updates the frontend configuration and uploads files to S3

set -e  # Exit on error

echo "🚀 Deploying Frontend to S3..."

# Check if we're in the right directory
if [ ! -d "terraform" ] || [ ! -d "frontend" ]; then
    echo "❌ Error: Please run this script from the project root directory"
    exit 1
fi

# Get Terraform outputs
echo "📊 Getting Terraform outputs..."
cd terraform

API_URL=$(terraform output -raw api_gateway_url 2>/dev/null || echo "")
BUCKET_NAME=$(terraform output -raw website_bucket_name 2>/dev/null || echo "")

if [ -z "$API_URL" ] || [ -z "$BUCKET_NAME" ]; then
    echo "❌ Error: Could not get Terraform outputs. Have you run 'terraform apply'?"
    exit 1
fi

cd ..

echo "✅ API Gateway URL: $API_URL"
echo "✅ S3 Bucket: $BUCKET_NAME"

# Update config.js with the API URL
echo "📝 Updating frontend/config.js..."
sed -i.bak "s|apiBaseUrl: '.*'|apiBaseUrl: '$API_URL'|g" frontend/config.js
rm -f frontend/config.js.bak

echo "✅ Config updated"

# Upload files to S3
echo "📤 Uploading files to S3..."

aws s3 sync frontend/ s3://$BUCKET_NAME/ \
    --exclude "*.bak" \
    --exclude ".gitkeep" \
    --cache-control "public, max-age=300" \
    --delete

echo "✅ Files uploaded"

# Get CloudFront distribution ID
DISTRIBUTION_ID=$(cd terraform && terraform output -raw cloudfront_distribution_id)

# Invalidate CloudFront cache
echo "🔄 Invalidating CloudFront cache..."
aws cloudfront create-invalidation \
    --distribution-id $DISTRIBUTION_ID \
    --paths "/*" \
    --no-cli-pager > /dev/null

echo "✅ Cache invalidated"

# Get website URL
WEBSITE_URL=$(cd terraform && terraform output -raw website_url)

echo ""
echo "🎉 Deployment complete!"
echo ""
echo "🌐 Website URL: $WEBSITE_URL"
echo ""
echo "⏳ Note: CloudFront may take 2-3 minutes to fully propagate changes."
echo "   If you see old content, wait a moment and refresh."
echo ""
