"""
Lambda function to add a new name to the contest spin wheel.

This function handles POST requests to /names endpoint, validates the input,
generates a unique identifier, and stores the name in DynamoDB.

Requirements: 2.1, 2.4, 2.5, 8.1, 8.2, 8.3, 8.4
"""

import json
import os
import uuid
import time
import logging
from typing import Dict, Any
from decimal import Decimal

import boto3
from botocore.exceptions import ClientError

# Custom JSON encoder to handle DynamoDB Decimal types
class DecimalEncoder(json.JSONEncoder):
    def default(self, obj):
        if isinstance(obj, Decimal):
            return int(obj) if obj % 1 == 0 else float(obj)
        return super(DecimalEncoder, self).default(obj)

# Configure CloudWatch logging
logger = logging.getLogger()
logger.setLevel(logging.INFO)

# Initialize DynamoDB resource
dynamodb = boto3.resource('dynamodb')
table_name = os.environ.get('TABLE_NAME', 'contest-spin-wheel-names')
table = dynamodb.Table(table_name)


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Handle POST /names requests to add a new participant name.
    
    Args:
        event: API Gateway event containing request body with name
        context: Lambda context object
        
    Returns:
        API Gateway response with status code, headers, and body
        
    Expected input format:
        {
            "body": "{\"name\": \"Alice Johnson\"}"
        }
        
    Success response format:
        {
            "statusCode": 200,
            "headers": {...},
            "body": "{\"id\": \"uuid\", \"timestamp\": 1704067200000, \"name\": \"Alice Johnson\"}"
        }
        
    Error response format:
        {
            "statusCode": 4xx or 5xx,
            "headers": {...},
            "body": "{\"error\": \"Error message\"}"
        }
    """
    # Log the incoming request for debugging
    logger.info(f"Received request: {json.dumps(event)}")
    
    try:
        # Parse request body
        if not event.get('body'):
            logger.warning("Request body is missing")
            return create_response(400, {'error': 'Request body is required'})
        
        try:
            body = json.loads(event['body'])
        except json.JSONDecodeError as e:
            logger.error(f"Invalid JSON in request body: {str(e)}")
            return create_response(400, {'error': 'Invalid JSON format in request body'})
        
        # Extract and validate name
        name = body.get('name')
        
        if not name:
            logger.warning("Name field is missing from request")
            return create_response(400, {'error': 'Name field is required'})
        
        if not isinstance(name, str):
            logger.warning(f"Name is not a string: {type(name)}")
            return create_response(400, {'error': 'Name must be a string'})
        
        # Trim whitespace and validate non-empty
        name = name.strip()
        
        if not name:
            logger.warning("Name is empty after trimming whitespace")
            return create_response(400, {'error': 'Name cannot be empty or contain only whitespace'})
        
        # Validate name length (max 100 characters as per design)
        if len(name) > 100:
            logger.warning(f"Name exceeds maximum length: {len(name)} characters")
            return create_response(400, {'error': 'Name cannot exceed 100 characters'})
        
        # Generate unique ID using UUID v4
        record_id = str(uuid.uuid4())
        
        # Get current timestamp in milliseconds
        timestamp = int(time.time() * 1000)
        
        # Create DynamoDB item
        item = {
            'id': record_id,
            'timestamp': timestamp,
            'name': name
        }
        
        # Put item to DynamoDB
        logger.info(f"Adding name to DynamoDB: {name} (id: {record_id})")
        table.put_item(Item=item)
        
        # Log success
        logger.info(f"Successfully added name: {name} with id: {record_id}")
        
        # Return success response with created record
        return create_response(200, item)
        
    except ClientError as e:
        # Handle DynamoDB-specific errors
        error_code = e.response['Error']['Code']
        error_message = e.response['Error']['Message']
        logger.error(f"DynamoDB error ({error_code}): {error_message}")
        
        return create_response(500, {
            'error': 'Database operation failed',
            'details': error_message
        })
        
    except Exception as e:
        # Handle unexpected errors
        logger.error(f"Unexpected error: {str(e)}", exc_info=True)
        
        return create_response(500, {
            'error': 'Internal server error',
            'details': str(e)
        })


def create_response(status_code: int, body: Dict[str, Any]) -> Dict[str, Any]:
    """
    Create a standardized API Gateway response with CORS headers.
    
    Args:
        status_code: HTTP status code
        body: Response body as dictionary
        
    Returns:
        API Gateway response object
    """
    return {
        'statusCode': status_code,
        'headers': {
            'Content-Type': 'application/json',
            'Access-Control-Allow-Origin': '*',  # CORS for all origins
            'Access-Control-Allow-Methods': 'POST, OPTIONS',
            'Access-Control-Allow-Headers': 'Content-Type'
        },
        'body': json.dumps(body, cls=DecimalEncoder)
    }
