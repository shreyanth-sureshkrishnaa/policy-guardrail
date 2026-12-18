# This file exists to lock CLI and provider compatibility so runs do not break on schema changes. 

terraform {
    required_version = ">= 1.6.0"

    required_providers {
        aws = {
            source = "hashicorp/aws"
            version = "~> 6.0"
        }

        # Lets terraform zip src/handler.py into .build/handler.zip deterministically using plan/apply.
        archive = {
            source = "hashicorp/archive"
            version = "~> 2.0"
        }
    }
}