terraform {
  required_version = ">= 1.12.0"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

# Managed random_password writes its generated result into terraform.tfstate in plaintext.
resource "random_password" "demo" {
  length  = 16
  special = false
}

# Redacted in CLI output only; still stored in plaintext in terraform.tfstate.
output "generated_password" {
  description = "Demo password redacted in terminal output but visible in plaintext state."
  value       = random_password.demo.result
  sensitive   = true
}
