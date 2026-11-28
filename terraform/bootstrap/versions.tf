# The small stack that survives between recording sessions.
terraform {
  required_version = ">= 1.9.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.74"
    }
  }

  backend "local" {} # state file stays here, git-ignored
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project  = "petclinic-lab"
      Owner    = var.owner
      Teardown = "final"
    }
  }
}

data "aws_caller_identity" "current" {}
