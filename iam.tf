
# 1. Define who can assume the IAM role.

data "aws_iam_policy_document" "lambda_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}


# 2. Create the IAM role.

resource "aws_iam_role" "guardrail_role" {
  name               = "${var.project_name}-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json
}


# 3. Define what the Lambda function can do.

data "aws_iam_policy_document" "guardrail_policy" {

  # DynamoDB permissions
  statement {
    actions   = ["dynamodb:PutItem"]
    resources = [aws_dynamodb_table.audits.arn]
  }

  # CloudWatch Logs permissions
  statement {
    actions = [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]

    resources = [
      "arn:aws:logs:${var.aws_region}:*:log-group:/aws/lambda/${var.project_name}:*"
    ]
  }

  # Bedrock permissions (conditional)
  dynamic "statement" {
    for_each = var.enable_bedrock && var.bedrock_model_id != "" ? [1] : []

    content {
      actions   = ["bedrock:InvokeModel"]
      resources = ["*"]
    }
  }
}


# 4. Attach permissions to the IAM role.

resource "aws_iam_role_policy" "guardrail_inline" {
  name   = "${var.project_name}-policy"
  role   = aws_iam_role.guardrail_role.id
  policy = data.aws_iam_policy_document.guardrail_policy.json
}
