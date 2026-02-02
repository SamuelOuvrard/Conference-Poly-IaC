#!/bin/bash

# Test API Endpoints Script
# This script tests all API endpoints to verify they're working

set -e

echo "🧪 Testing API Endpoints..."

# Get API URL from Terraform
cd terraform
API_URL=$(terraform output -raw api_gateway_url)
cd ..

echo "📍 API URL: $API_URL"
echo ""

# Test 1: List names (should return empty array initially)
echo "1️⃣  Testing GET /names..."
RESPONSE=$(curl -s -w "\n%{http_code}" "$API_URL/names")
HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | sed '$d')

if [ "$HTTP_CODE" = "200" ]; then
    echo "✅ GET /names - Success"
    echo "   Response: $BODY"
else
    echo "❌ GET /names - Failed (HTTP $HTTP_CODE)"
    echo "   Response: $BODY"
    echo ""
    echo "🔍 Checking CloudWatch logs..."
    aws logs tail /aws/lambda/dev-spin-wheel-contest-list-names --since 2m
    exit 1
fi

echo ""

# Test 2: Add a name
echo "2️⃣  Testing POST /names..."
RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "$API_URL/names" \
    -H "Content-Type: application/json" \
    -d '{"name": "Test User"}')
HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | sed '$d')

if [ "$HTTP_CODE" = "200" ]; then
    echo "✅ POST /names - Success"
    echo "   Response: $BODY"
    # Extract ID for deletion test
    NAME_ID=$(echo "$BODY" | grep -o '"id":"[^"]*"' | cut -d'"' -f4)
else
    echo "❌ POST /names - Failed (HTTP $HTTP_CODE)"
    echo "   Response: $BODY"
fi

echo ""

# Test 3: List names again (should have 1 name now)
echo "3️⃣  Testing GET /names (after adding)..."
RESPONSE=$(curl -s "$API_URL/names")
echo "✅ Response: $RESPONSE"

echo ""

# Test 4: Delete the name
if [ -n "$NAME_ID" ]; then
    echo "4️⃣  Testing DELETE /names/$NAME_ID..."
    RESPONSE=$(curl -s -w "\n%{http_code}" -X DELETE "$API_URL/names/$NAME_ID")
    HTTP_CODE=$(echo "$RESPONSE" | tail -1)
    BODY=$(echo "$RESPONSE" | sed '$d')
    
    if [ "$HTTP_CODE" = "200" ]; then
        echo "✅ DELETE /names - Success"
        echo "   Response: $BODY"
    else
        echo "❌ DELETE /names - Failed (HTTP $HTTP_CODE)"
        echo "   Response: $BODY"
    fi
fi

echo ""
echo "🎉 API testing complete!"
