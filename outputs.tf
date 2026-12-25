# The values that Terraform should display after deployment. 

output "dynamodb_table_name" {
  description = "Name of the audit DynamoDB table"
  value       = aws_dynamodb_table.audits.name
}

output "lambda_role_arn" {
  description = "ARN of the Lambda IAM role"
  value       = aws_iam_role.guardrail_role.arn
}
