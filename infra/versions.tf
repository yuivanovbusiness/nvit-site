# versions.tf: which Terraform and which plugin to use, and where the state is kept

terraform {
  required_version = ">= 1.10" # refuse to run with an older Terraform

  # Plugins ("providers") this project needs, downloaded by terraform init
  required_providers {
    aws = {
      source  = "hashicorp/aws" # the official AWS plugin from the Terraform Registry
      version = "~> 6.0"        # any 6.x version, never 7.0
    }
  }

  # The state file lives in your S3 bucket (Step 4.1).
  # The braces are empty on purpose: the bucket name and the other settings
  # come from backend.hcl, so they are not written in the code.
  backend "s3" {}
}

# Settings for the AWS plugin: which region every resource goes to
provider "aws" {
  region = var.region # us-east-1 unless terraform.tfvars says otherwise

  # Every resource gets these tags, so you can find them all in the console
  default_tags {
    tags = {
      Project   = var.project # nvit-site
      ManagedBy = "terraform" # "do not change by hand"
      Course    = "CDOPS"
    }
  }
}
