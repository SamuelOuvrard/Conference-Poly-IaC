# Deploy Frontend to S3 Script (PowerShell)
# This script updates the frontend configuration and uploads files to S3

$ErrorActionPreference = "Stop"

Write-Host "🚀 Deploying Frontend to S3..." -ForegroundColor Green

# Check if we're in the right directory
if (-not (Test-Path "terraform") -or -not (Test-Path "frontend")) {
    Write-Host "❌ Error: Please run this script from the project root directory" -ForegroundColor Red
    exit 1
}

# Get Terraform outputs
Write-Host "📊 Getting Terraform outputs..." -ForegroundColor Cyan
Push-Location terraform

try {
    $API_URL = terraform output -raw api_gateway_url 2>$null
    $BUCKET_NAME = terraform output -raw website_bucket_name 2>$null
} catch {
    Write-Host "❌ Error: Could not get Terraform outputs. Have you run 'terraform apply'?" -ForegroundColor Red
    Pop-Location
    exit 1
}

Pop-Location

if ([string]::IsNullOrEmpty($API_URL) -or [string]::IsNullOrEmpty($BUCKET_NAME)) {
    Write-Host "❌ Error: Could not get Terraform outputs. Have you run 'terraform apply'?" -ForegroundColor Red
    exit 1
}

Write-Host "✅ API Gateway URL: $API_URL" -ForegroundColor Green
Write-Host "✅ S3 Bucket: $BUCKET_NAME" -ForegroundColor Green

# Update config.js with the API URL
Write-Host "📝 Updating frontend/config.js..." -ForegroundColor Cyan
$configContent = Get-Content "frontend/config.js" -Raw
$configContent = $configContent -replace "apiBaseUrl: '[^']*'", "apiBaseUrl: '$API_URL'"
Set-Content "frontend/config.js" -Value $configContent

Write-Host "✅ Config updated" -ForegroundColor Green

# Upload files to S3
Write-Host "📤 Uploading files to S3..." -ForegroundColor Cyan

aws s3 sync frontend/ "s3://$BUCKET_NAME/" `
    --exclude "*.bak" `
    --exclude ".gitkeep" `
    --cache-control "public, max-age=300" `
    --delete

Write-Host "✅ Files uploaded" -ForegroundColor Green

# Get CloudFront distribution ID
Push-Location terraform
$DISTRIBUTION_ID = terraform output -raw cloudfront_distribution_id
Pop-Location

# Invalidate CloudFront cache
Write-Host "🔄 Invalidating CloudFront cache..." -ForegroundColor Cyan
aws cloudfront create-invalidation `
    --distribution-id $DISTRIBUTION_ID `
    --paths "/*" `
    --no-cli-pager | Out-Null

Write-Host "✅ Cache invalidated" -ForegroundColor Green

# Get website URL
Push-Location terraform
$WEBSITE_URL = terraform output -raw website_url
Pop-Location

Write-Host ""
Write-Host "🎉 Deployment complete!" -ForegroundColor Green
Write-Host ""
Write-Host "🌐 Website URL: $WEBSITE_URL" -ForegroundColor Cyan
Write-Host ""
Write-Host "⏳ Note: CloudFront may take 2-3 minutes to fully propagate changes." -ForegroundColor Yellow
Write-Host "   If you see old content, wait a moment and refresh."
Write-Host ""
