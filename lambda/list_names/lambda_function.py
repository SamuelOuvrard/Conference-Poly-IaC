"""
Lambda function to list all names from the contest spin wheel.

This function handles GET requests to /names endpoint, scans the DynamoDB table,
sorts results by timestamp descending, and returns all participant names.

Requirements: 2.3, 2.4, 2.5, 8.1, 8.2, 8.3, 8.4
"""

import json
import os
import logging
from typing import Dict, Any, List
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
    Handle GET /names requests to retrieve all participant names.
    
    Args:
        event: API Gateway event
        context: Lambda context object
        
    Returns:
        API Gateway response with status code, headers, and body
        
    Success response format:
        {
            "statusCode": 200,
            "headers": {...},
            "body": "[{\"id\": \"uuid1\", \"timestamp\": 1704067200000, \"name\": \"Alice\"}, ...]"
        }
        
    Error response format:
        {
            "statusCode": 5xx,
            "headers": {...},
            "body": "{\"error\": \"Error message\"}"
        }
    """
    # Log the incoming request for debugging
    logger.info(f"Received list names request")
    
    try:
        # Scan DynamoDB table to retrieve all items
        # Note: Scan is acceptable for this use case as we expect a small dataset
        # For larger datasets, consider using Query with pagination
        logger.info(f"Scanning DynamoDB table: {table_name}")
        
        response = table.scan()
        items = response.get('Items', [])
        
        # Handle pagination if there are more items
        # DynamoDB scan returns up to 1MB of data per call
        while 'LastEvaluatedKey' in response:
            logger.info("Fetching additional items from DynamoDB (pagination)")
            response = table.scan(ExclusiveStartKey=response['LastEvaluatedKey'])
            items.extend(response.get('Items', []))
        
        # Sort results by timestamp in descending order (newest first)
        # This ensures the most recently added names appear first in the UI
        sorted_items = sorted(items, key=lambda x: x.get('timestamp', 0), reverse=True)
        
        # Log success
        logger.info(f"Successfully retrieved {len(sorted_items)} names from DynamoDB")
        
        # Return success response with array of name records
        # Note: We return the full array directly, not wrapped in an object
        return create_response(200, sorted_items)
        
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


def create_response(status_code: int, body: Any) -> Dict[str, Any]:
    """
    Create a standardized API Gateway response with CORS headers.
    
    Args:
        status_code: HTTP status code
        body: Response body (can be dict, list, or any JSON-serializable object)
        
    Returns:
        API Gateway response object
    """
    return {
        'statusCode': status_code,
        'headers': {
            'Content-Type': 'application/json',
            'Access-Control-Allow-Origin': '*',  # CORS for all origins
            'Access-Control-Allow-Methods': 'GET, OPTIONS',
            'Access-Control-Allow-Headers': 'Content-Type'
        },
        'body': json.dumps(body, cls=DecimalEncoder)
    }
