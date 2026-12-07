terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.7.0"
    }
  }
}

# 1. Sensitive value: redacted in CLI, STILL stored in plaintext inside terraform.tfstate
resource "local_file" "sensitive_demo" {
  filename = "${path.module}/sensitive-demo.txt"
  content  = var.sensitive_demo_secret
}

output "sensitive_file_content" {
  description = "Redacted in CLI output, but stored in plaintext in state."
  value       = local_file.sensitive_demo.content
  sensitive   = true
}

output "sensitive_file_path" {
  description = "Non-sensitive path to the local demo file."
  value       = local_file.sensitive_demo.filename
}

# 2. Ephemeral value flow (Terraform 1.10+): omitted from state and plan files
module "token_helper" {
  source    = "./modules/token_helper"
  raw_token = var.ephemeral_api_token
}

locals {
  # Implicitly ephemeral because it references an ephemeral child module output.
  # Valid in provider blocks, provisioner/connection blocks, other ephemeral blocks,
  # or provider write-only (_wo) arguments (Terraform 1.11+).
  runtime_session_token = module.token_helper.ephemeral_token_bundle
}
