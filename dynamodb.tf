# Defines the specifications of the DynamoDB Table. 

resource "aws_dynamodb_table" "audits" {
  name           = "${var.project_name}-audits"
  billing_mode   = "PROVISIONED"
  read_capacity  = 1
  write_capacity = 1
  hash_key       = "pk"

  attribute {
    name = "pk"
    type = "S"
  }

  tags = {
    Project = var.project_name
    Managed = "terraform"
  }
}