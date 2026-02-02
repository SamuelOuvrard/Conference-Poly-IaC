"""
Lambda function to delete a name from the contest spin wheel.

This function handles DELETE requests to /names/{id} endpoint, validates the input,
finds the item in DynamoDB by id, and deletes it.

Requirements: 2.2, 2.4, 2.5, 8.1, 8.2, 8.3, 8.4
"""

import json
import os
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
    Handle DELETE /names/{id} requests to remove a participant name.
    
    Args:
        event: API Gateway event containing path parameters with id
        context: Lambda context object
        
    Returns:
        API Gateway response with status code, headers, and body
        
    Expected input format:
        {
            "pathParameters": {
                "id": "a1b2c3d4-e5f6-7890-abcd-ef1234567890"
            }
        }
        
    Success response format:
        {
            "statusCode": 200,
            "headers": {...},
            "body": "{\"message\": \"Name deleted successfully\"}"
        }
        
    Error response format:
        {
            "statusCode": 4xx or 5xx,
            "headers": {...},
            "body": "{\"error\": \"Error message\"}"
        }
    """
    # Log the incoming request for debugging
    logger.info(f"Received delete request: {json.dumps(event)}")
    
    try:
        # Extract id from path parameters
        path_parameters = event.get('pathParameters')
        
        if not path_parameters:
            logger.warning("Path parameters are missing")
            return create_response(400, {'error': 'Path parameters are required'})
        
        record_id = path_parameters.get('id')
        
        if not record_id:
            logger.warning("ID parameter is missing from path")
            return create_response(400, {'error': 'ID parameter is required'})
        
        if not isinstance(record_id, str) or not record_id.strip():
            logger.warning(f"Invalid ID format: {record_id}")
            return create_response(400, {'error': 'ID must be a non-empty string'})
        
        record_id = record_id.strip()
        
        # Query DynamoDB to find the item by id
        # Since we only have the partition key (id), we need to scan to find the item
        # In a production system, we might use a GSI or store timestamp separately
        logger.info(f"Scanning DynamoDB for item with id: {record_id}")
        
        try:
            response = table.scan(
                FilterExpression='id = :id',
                ExpressionAttributeValues={
                    ':id': record_id
                }
            )
        except ClientError as e:
            error_code = e.response['Error']['Code']
            error_message = e.response['Error']['Message']
            logger.error(f"DynamoDB scan error ({error_code}): {error_message}")
            
            return create_response(500, {
                'error': 'Database query failed',
                'details': error_message
            })
        
        # Check if item was found
        items = response.get('Items', [])
        
        if not items:
            logger.warning(f"No item found with id: {record_id}")
            return create_response(404, {
                'error': 'Name not found',
                'id': record_id
            })
        
        # Get the first matching item (should only be one due to UUID uniqueness)
        item = items[0]
        item_id = item['id']
        item_timestamp = item['timestamp']
        
        logger.info(f"Found item to delete: id={item_id}, timestamp={item_timestamp}, name={item.get('name')}")
        
        # Delete the item from DynamoDB using both partition key and sort key
        try:
            table.delete_item(
                Key={
                    'id': item_id,
                    'timestamp': item_timestamp
                }
            )
        except ClientError as e:
            error_code = e.response['Error']['Code']
            error_message = e.response['Error']['Message']
            logger.error(f"DynamoDB delete error ({error_code}): {error_message}")
            
            return create_response(500, {
                'error': 'Database delete operation failed',
                'details': error_message
            })
        
        # Log success
        logger.info(f"Successfully deleted name with id: {record_id}")
        
        # Return success response
        return create_response(200, {
            'message': 'Name deleted successfully',
            'id': record_id
        })
        
    except ClientError as e:
        # Handle DynamoDB-specific errors not caught above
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
            'Access-Control-Allow-Methods': 'DELETE, OPTIONS',
            'Access-Control-Allow-Headers': 'Content-Type'
        },
        'body': json.dumps(body, cls=DecimalEncoder)
    }
