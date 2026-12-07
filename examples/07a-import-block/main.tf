terraform {
  required_version = ">= 1.12.0"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

# hashicorp/random's random_string resource officially implements ImportState
# (documented under "## Import" in the Terraform Registry).
# Here we simulate bringing an existing 14-character token ("legacy-app-001")
# under Terraform management via a declarative import block (Terraform 1.5+).
import {
  to = random_string.legacy_token
  id = "legacy-app-001"
}

resource "random_string" "legacy_token" {
  length  = 14
  lower   = true
  upper   = true
  numeric = true
  special = true
}

output "imported_token" {
  description = "Existing string value brought into Terraform state via the import block."
  value       = random_string.legacy_token.result
}
