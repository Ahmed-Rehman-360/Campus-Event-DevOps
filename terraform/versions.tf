# Terraform and provider versions for Phase 2.
# Run on the control machine (Terraform EC2, user ubuntu), which already
# has Terraform and the AWS CLI configured. No provider or version is
# pinned to an exact patch release: the "~>" ranges below accept the
# patch releases available when this project runs, without jumping to a
# new major version that could change resource behaviour.

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }
}
