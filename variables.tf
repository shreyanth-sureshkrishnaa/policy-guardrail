variable "aws_region" {
    type = string
    default = "ap-southeast-2" # TODO: Verify this.
    description = "Target AWS region."
}

variable "project_name" {
    type = string
    default = "policy-guardrail"
    description = "Prefix for IAM, Lambda, DynamoDB, and log resources."
}

variable "enable_bedrock" {
    type = bool
    default = false
    description = "Keep false for zero-token iteration; true enables bedrock."
}

variable "bedrock_model_id" {
    type = string
    default = ""
    description = "Bedrock model ID when enable_bedrock is true."
}