"""
Lambda function to upload and process CSV files for the contest spin wheel.

This function handles POST requests to /upload-csv endpoint, validates CSV format,
parses names from the CSV content, and bulk inserts them into DynamoDB.

Requirements: 3.1, 3.2, 3.3, 3.4, 3.5, 8.1, 8.2, 8.3, 8.4, 8.5
"""

import json
import os
import uuid
import time
import logging
import csv
from io import StringIO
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

# Constants
MAX_BATCH_SIZE = 25  # DynamoDB BatchWriteItem limit


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Handle POST /upload-csv requests to bulk import participant names from CSV.
    
    Args:
        event: API Gateway event containing request body with CSV content
        context: Lambda context object
        
    Returns:
        API Gateway response with status code, headers, and body
        
    Expected input format:
        {
            "body": "{\"csv_content\": \"Name\\nAlice Johnson\\nBob Smith\\n\"}"
        }
        
    Success response format:
        {
            "statusCode": 200,
            "headers": {...},
            "body": "{\"message\": \"CSV processed successfully\", \"count\": 2}"
        }
        
    Error response format:
        {
            "statusCode": 4xx or 5xx,
            "headers": {...},
            "body": "{\"error\": \"Error message\"}"
        }
    """
    # Log the incoming request for debugging
    logger.info(f"Received CSV upload request")
    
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
        
        # Extract CSV content
        csv_content = body.get('csv_content')
        
        if not csv_content:
            logger.warning("csv_content field is missing from request")
            return create_response(400, {'error': 'csv_content field is required'})
        
        if not isinstance(csv_content, str):
            logger.warning(f"csv_content is not a string: {type(csv_content)}")
            return create_response(400, {'error': 'csv_content must be a string'})
        
        # Parse and validate CSV
        logger.info("Parsing CSV content")
        try:
            names = parse_csv(csv_content)
        except ValueError as e:
            logger.warning(f"CSV validation error: {str(e)}")
            return create_response(400, {'error': str(e)})
        
        if not names:
            logger.warning("No valid names found in CSV")
            return create_response(400, {'error': 'CSV contains no valid names'})
        
        logger.info(f"Parsed {len(names)} names from CSV")
        
        # Generate items for DynamoDB
        items = []
        current_time = int(time.time() * 1000)
        
        for name in names:
            item = {
                'id': str(uuid.uuid4()),
                'timestamp': current_time,
                'name': name
            }
            items.append(item)
            # Increment timestamp slightly to maintain order
            current_time += 1
        
        # Batch write items to DynamoDB
        logger.info(f"Writing {len(items)} items to DynamoDB in batches")
        batch_write_items(items)
        
        # Log success
        logger.info(f"Successfully processed CSV and added {len(items)} names")
        
        # Return success response with count
        return create_response(200, {
            'message': 'CSV processed successfully',
            'count': len(items)
        })
        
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


def parse_csv(csv_content: str) -> List[str]:
    """
    Parse CSV content and extract names.
    
    Validates that the CSV has a header row "Name" and extracts all names
    from subsequent rows, skipping empty rows and trimming whitespace.
    
    Args:
        csv_content: CSV content as string
        
    Returns:
        List of parsed names
        
    Raises:
        ValueError: If CSV format is invalid
    """
    # Create a StringIO object to read CSV content
    csv_file = StringIO(csv_content)
    
    try:
        # Use csv.reader to parse the content
        csv_reader = csv.reader(csv_file)
        
        # Read all rows
        rows = list(csv_reader)
        
        if not rows:
            raise ValueError('CSV file is empty')
        
        # Validate header row
        header = rows[0]
        
        if not header:
            raise ValueError('CSV file has no header row')
        
        # Check if first column header is "Name" (case-insensitive)
        if len(header) == 0 or header[0].strip().lower() != 'name':
            raise ValueError('CSV header must be "Name"')
        
        # Parse data rows (skip header)
        names = []
        
        for i, row in enumerate(rows[1:], start=2):  # Start at 2 for line numbering
            # Skip empty rows
            if not row or not row[0]:
                logger.debug(f"Skipping empty row at line {i}")
                continue
            
            # Extract and trim name from first column
            name = row[0].strip()
            
            # Skip if name is empty after trimming
            if not name:
                logger.debug(f"Skipping empty name at line {i}")
                continue
            
            # Validate name length (max 100 characters as per design)
            if len(name) > 100:
                logger.warning(f"Name at line {i} exceeds maximum length: {len(name)} characters")
                raise ValueError(f'Name at line {i} exceeds maximum length of 100 characters')
            
            names.append(name)
        
        return names
        
    except csv.Error as e:
        logger.error(f"CSV parsing error: {str(e)}")
        raise ValueError(f'Invalid CSV format: {str(e)}')


def batch_write_items(items: List[Dict[str, Any]]) -> None:
    """
    Write items to DynamoDB in batches of 25 (DynamoDB limit).
    
    Args:
        items: List of items to write to DynamoDB
        
    Raises:
        ClientError: If DynamoDB operation fails
    """
    # Process items in batches of 25
    for i in range(0, len(items), MAX_BATCH_SIZE):
        batch = items[i:i + MAX_BATCH_SIZE]
        
        logger.info(f"Writing batch {i // MAX_BATCH_SIZE + 1} with {len(batch)} items")
        
        # Prepare batch write request
        request_items = {
            table_name: [
                {'PutRequest': {'Item': item}}
                for item in batch
            ]
        }
        
        # Execute batch write with retry logic for unprocessed items
        unprocessed_items = request_items
        retry_count = 0
        max_retries = 3
        
        while unprocessed_items and retry_count < max_retries:
            try:
                response = dynamodb.batch_write_item(RequestItems=unprocessed_items)
                unprocessed_items = response.get('UnprocessedItems', {})
                
                if unprocessed_items:
                    retry_count += 1
                    logger.warning(f"Batch write has {len(unprocessed_items.get(table_name, []))} unprocessed items, retry {retry_count}/{max_retries}")
                    # Exponential backoff
                    time.sleep(0.1 * (2 ** retry_count))
                    
            except ClientError as e:
                logger.error(f"Batch write error: {str(e)}")
                raise
        
        if unprocessed_items:
            logger.error(f"Failed to process all items after {max_retries} retries")
            raise Exception(f'Failed to write all items to DynamoDB after {max_retries} retries')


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
