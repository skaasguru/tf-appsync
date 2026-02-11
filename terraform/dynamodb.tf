resource "aws_dynamodb_table" "main" {
  name         = "${var.project_name}-table"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "PK"
  range_key    = "SK"

  attribute {
    name = "PK"
    type = "S"
  }

  attribute {
    name = "SK"
    type = "S"
  }

  attribute {
    name = "GSI_PK"
    type = "S"
  }

  attribute {
    name = "GSI_SK"
    type = "S"
  }

  attribute {
    name = "AUTHOR_PK"
    type = "S"
  }

  attribute {
    name = "AUTHOR_SK"
    type = "S"
  }

  global_secondary_index {
    name            = "gsi_list"
    hash_key         = "GSI_PK"
    range_key        = "GSI_SK"
    projection_type  = "ALL"
  }

  global_secondary_index {
    name            = "gsi_by_author"
    hash_key         = "AUTHOR_PK"
    range_key        = "AUTHOR_SK"
    projection_type  = "ALL"
  }
}
