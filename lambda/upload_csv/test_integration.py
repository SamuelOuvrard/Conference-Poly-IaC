"""
Integration test to verify the CSV upload Lambda function works end-to-end.

This test demonstrates the expected behavior with sample CSV data.
"""

import json
import sys
from unittest.mock import MagicMock

# Mock AWS SDK modules
sys.modules['boto3'] = MagicMock()
sys.modules['botocore'] = MagicMock()
sys.modules['botocore.exceptions'] = MagicMock()

from lambda_function import lambda_handler, parse_csv


def test_csv_parsing():
    """Test CSV parsing with various formats."""
    
    print("Test 1: Valid CSV with multiple names")
    csv_content = """Name
Alice Johnson
Bob Smith
Carol Williams
David Brown"""
    
    names = parse_csv(csv_content)
    print(f"  ✓ Parsed {len(names)} names: {names}")
    assert len(names) == 4
    
    print("\nTest 2: CSV with empty rows")
    csv_content = """Name
Alice Johnson

Bob Smith
  
Carol Williams"""
    
    names = parse_csv(csv_content)
    print(f"  ✓ Parsed {len(names)} names (skipped empty rows): {names}")
    assert len(names) == 3
    
    print("\nTest 3: CSV with whitespace")
    csv_content = """Name
  Alice Johnson  
  Bob Smith  """
    
    names = parse_csv(csv_content)
    print(f"  ✓ Parsed {len(names)} names (trimmed whitespace): {names}")
    assert names[0] == "Alice Johnson"
    assert names[1] == "Bob Smith"
    
    print("\nTest 4: Invalid CSV header")
    csv_content = """FirstName
Alice Johnson"""
    
    try:
        names = parse_csv(csv_content)
        print("  ✗ Should have raised ValueError")
        assert False
    except ValueError as e:
        print(f"  ✓ Correctly rejected invalid header: {e}")
    
    print("\nTest 5: Empty CSV")
    csv_content = ""
    
    try:
        names = parse_csv(csv_content)
        print("  ✗ Should have raised ValueError")
        assert False
    except ValueError as e:
        print(f"  ✓ Correctly rejected empty CSV: {e}")
    
    print("\n✅ All CSV parsing tests passed!")


def test_lambda_handler_mock():
    """Test Lambda handler with mocked DynamoDB."""
    
    print("\nTest 6: Lambda handler with valid CSV")
    
    # Create a mock event
    event = {
        'body': json.dumps({
            'csv_content': 'Name\nAlice Johnson\nBob Smith\nCarol Williams'
        })
    }
    
    # Mock the batch_write_items function
    import lambda_function
    original_batch_write = lambda_function.batch_write_items
    lambda_function.batch_write_items = lambda items: None
    
    try:
        response = lambda_handler(event, None)
        
        print(f"  Status Code: {response['statusCode']}")
        body = json.loads(response['body'])
        print(f"  Response Body: {body}")
        
        assert response['statusCode'] == 200
        assert body['count'] == 3
        assert 'successfully' in body['message'].lower()
        
        print("  ✓ Lambda handler returned success response")
        
    finally:
        # Restore original function
        lambda_function.batch_write_items = original_batch_write
    
    print("\nTest 7: Lambda handler with invalid CSV")
    
    event = {
        'body': json.dumps({
            'csv_content': 'InvalidHeader\nAlice Johnson'
        })
    }
    
    response = lambda_handler(event, None)
    
    print(f"  Status Code: {response['statusCode']}")
    body = json.loads(response['body'])
    print(f"  Response Body: {body}")
    
    assert response['statusCode'] == 400
    assert 'error' in body
    
    print("  ✓ Lambda handler correctly rejected invalid CSV")
    
    print("\n✅ All Lambda handler tests passed!")


if __name__ == '__main__':
    print("=" * 60)
    print("CSV Upload Lambda Function - Integration Tests")
    print("=" * 60)
    print()
    
    test_csv_parsing()
    test_lambda_handler_mock()
    
    print("\n" + "=" * 60)
    print("🎉 All integration tests passed successfully!")
    print("=" * 60)
