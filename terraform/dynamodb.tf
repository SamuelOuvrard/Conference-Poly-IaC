# DynamoDB Table Configuration for Spin Wheel Contest Application
# This file defines the DynamoDB table that stores participant names

# DynamoDB Table Resource
# This table stores all participant names for the spin wheel contest
# Key Design Decisions:
# - Partition Key (id): UUID v4 string for unique identification
# - Sort Key (timestamp): Unix timestamp in milliseconds for ordering
# - Billing Mode: PAY_PER_REQUEST for automatic scaling and cost optimization
# - No provisioned capacity needed - scales automatically with demand
resource "aws_dynamodb_table" "names" {
  # Table name includes environment for multi-environment deployments
  name = "${var.environment}-contest-spin-wheel-names"

  # PAY_PER_REQUEST billing mode (on-demand)
  # This eliminates the need to provision read/write capacity units
  # You only pay for actual requests, making it cost-effective for variable workloads
  # Ideal for applications with unpredictable traffic patterns
  billing_mode = "PAY_PER_REQUEST"

  # Partition Key (Hash Key)
  # The 'id' attribute is a UUID v4 string that uniquely identifies each participant
  # DynamoDB uses this key to distribute data across partitions for scalability
  hash_key = "id"

  # Sort Key (Range Key)
  # The 'timestamp' attribute allows sorting and querying within a partition
  # Stored as a number (Unix timestamp in milliseconds)
  # Enables chronological ordering of participants
  range_key = "timestamp"

  # Attribute Definitions
  # Only keys need to be defined here; other attributes are schemaless
  # DynamoDB is a NoSQL database - non-key attributes don't need to be declared
  attribute {
    name = "id"
    type = "S" # String type for UUID
  }

  attribute {
    name = "timestamp"
    type = "N" # Number type for Unix timestamp
  }

  # Tags are automatically applied via the provider's default_tags configuration
  # Additional tags can be added here if needed for specific requirements
  tags = {
    Name        = "${var.environment}-contest-spin-wheel-names"
    Description = "Stores participant names for the spin wheel contest"
  }
}
