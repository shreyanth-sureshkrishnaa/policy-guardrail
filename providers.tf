# Terraform uses the AWS provider to communicate with AWS. 

# Which AWS Provider should Terraform use, and which region should it target?

provider "aws" {
    region = var.aws_region
}