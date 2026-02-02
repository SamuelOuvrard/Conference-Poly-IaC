"""
Unit tests for the upload_csv Lambda function.

Tests CSV parsing, validation, and error handling.
"""

import json
import unittest
from unittest.mock import Mock, patch, MagicMock
import sys

# Mock boto3 and botocore before importing lambda_function
sys.modules['boto3'] = MagicMock()
sys.modules['botocore'] = MagicMock()
sys.modules['botocore.exceptions'] = MagicMock()

from lambda_function import lambda_handler, parse_csv, batch_write_items


class TestParseCSV(unittest.TestCase):
    """Test CSV parsing functionality."""
    
    def test_parse_valid_csv(self):
        """Test parsing a valid CSV with multiple names."""
        csv_content = "Name\nAlice Johnson\nBob Smith\nCarol Williams"
        names = parse_csv(csv_content)
        
        self.assertEqual(len(names), 3)
        self.assertEqual(names[0], "Alice Johnson")
        self.assertEqual(names[1], "Bob Smith")
        self.assertEqual(names[2], "Carol Williams")
    
    def test_parse_csv_with_whitespace(self):
        """Test that whitespace is trimmed from names."""
        csv_content = "Name\n  Alice Johnson  \n  Bob Smith  "
        names = parse_csv(csv_content)
        
        self.assertEqual(len(names), 2)
        self.assertEqual(names[0], "Alice Johnson")
        self.assertEqual(names[1], "Bob Smith")
    
    def test_parse_csv_skip_empty_rows(self):
        """Test that empty rows are skipped."""
        csv_content = "Name\nAlice Johnson\n\nBob Smith\n  \nCarol Williams"
        names = parse_csv(csv_content)
        
        self.assertEqual(len(names), 3)
        self.assertEqual(names[0], "Alice Johnson")
        self.assertEqual(names[1], "Bob Smith")
        self.assertEqual(names[2], "Carol Williams")
    
    def test_parse_csv_case_insensitive_header(self):
        """Test that header validation is case-insensitive."""
        csv_content = "name\nAlice Johnson\nBob Smith"
        names = parse_csv(csv_content)
        
        self.assertEqual(len(names), 2)
        self.assertEqual(names[0], "Alice Johnson")
    
    def test_parse_csv_invalid_header(self):
        """Test that invalid header raises ValueError."""
        csv_content = "FirstName\nAlice Johnson"
        
        with self.assertRaises(ValueError) as context:
            parse_csv(csv_content)
        
        self.assertIn('header must be "Name"', str(context.exception))
    
    def test_parse_csv_empty_file(self):
        """Test that empty CSV raises ValueError."""
        csv_content = ""
        
        with self.assertRaises(ValueError) as context:
            parse_csv(csv_content)
        
        self.assertIn('empty', str(context.exception).lower())
    
    def test_parse_csv_only_header(self):
        """Test CSV with only header returns empty list."""
        csv_content = "Name"
        names = parse_csv(csv_content)
        
        self.assertEqual(len(names), 0)
    
    def test_parse_csv_name_too_long(self):
        """Test that names exceeding 100 characters raise ValueError."""
        long_name = "A" * 101
        csv_content = f"Name\n{long_name}"
        
        with self.assertRaises(ValueError) as context:
            parse_csv(csv_content)
        
        self.assertIn('exceeds maximum length', str(context.exception))


class TestLambdaHandler(unittest.TestCase):
    """Test Lambda handler function."""
    
    @patch('lambda_function.batch_write_items')
    def test_successful_csv_upload(self, mock_batch_write):
        """Test successful CSV upload."""
        event = {
            'body': json.dumps({
                'csv_content': 'Name\nAlice Johnson\nBob Smith'
            })
        }
        
        response = lambda_handler(event, None)
        
        self.assertEqual(response['statusCode'], 200)
        body = json.loads(response['body'])
        self.assertEqual(body['count'], 2)
        self.assertIn('successfully', body['message'].lower())
        
        # Verify batch_write_items was called
        mock_batch_write.assert_called_once()
        items = mock_batch_write.call_args[0][0]
        self.assertEqual(len(items), 2)
    
    def test_missing_body(self):
        """Test error when request body is missing."""
        event = {}
        
        response = lambda_handler(event, None)
        
        self.assertEqual(response['statusCode'], 400)
        body = json.loads(response['body'])
        self.assertIn('error', body)
    
    def test_invalid_json(self):
        """Test error when request body is invalid JSON."""
        event = {
            'body': 'not valid json'
        }
        
        response = lambda_handler(event, None)
        
        self.assertEqual(response['statusCode'], 400)
        body = json.loads(response['body'])
        self.assertIn('error', body)
        self.assertIn('JSON', body['error'])
    
    def test_missing_csv_content(self):
        """Test error when csv_content field is missing."""
        event = {
            'body': json.dumps({
                'other_field': 'value'
            })
        }
        
        response = lambda_handler(event, None)
        
        self.assertEqual(response['statusCode'], 400)
        body = json.loads(response['body'])
        self.assertIn('csv_content', body['error'])
    
    @patch('lambda_function.batch_write_items')
    def test_invalid_csv_format(self, mock_batch_write):
        """Test error when CSV format is invalid."""
        event = {
            'body': json.dumps({
                'csv_content': 'InvalidHeader\nAlice Johnson'
            })
        }
        
        response = lambda_handler(event, None)
        
        self.assertEqual(response['statusCode'], 400)
        body = json.loads(response['body'])
        self.assertIn('error', body)
        
        # batch_write_items should not be called
        mock_batch_write.assert_not_called()
    
    @patch('lambda_function.batch_write_items')
    def test_empty_csv(self, mock_batch_write):
        """Test error when CSV has no valid names."""
        event = {
            'body': json.dumps({
                'csv_content': 'Name\n\n  \n'
            })
        }
        
        response = lambda_handler(event, None)
        
        self.assertEqual(response['statusCode'], 400)
        body = json.loads(response['body'])
        self.assertIn('no valid names', body['error'].lower())


if __name__ == '__main__':
    unittest.main()
