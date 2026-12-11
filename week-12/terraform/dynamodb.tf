resource "aws_dynamodb_table" "properties" {
  name         = "${var.project_name}-properties"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "L_ListingID"

  attribute {
    name = "L_ListingID"
    type = "S"
  }

  server_side_encryption {
    enabled = true
  }
}
