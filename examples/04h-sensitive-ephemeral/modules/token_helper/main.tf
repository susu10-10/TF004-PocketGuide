terraform {
  required_version = ">= 1.12.0"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = ">= 3.7.0"
    }
  }
}

variable "raw_token" {
  description = "Ephemeral token passed from the root module."
  type        = string
  ephemeral   = true
}

# Ephemeral resource (Terraform 1.10+): generated only for the current operation, never stored in state.
ephemeral "random_password" "session_key" {
  length  = 16
  special = false
}

# Any local referencing an ephemeral value automatically becomes ephemeral.
locals {
  ephemeral_bundle = "${var.raw_token}:${ephemeral.random_password.session_key.result}"
}

# Child modules may expose ephemeral = true outputs (root modules cannot).
output "ephemeral_token_bundle" {
  description = "Ephemeral token bundle usable only in ephemeral contexts by the caller."
  value       = local.ephemeral_bundle
  ephemeral   = true
}
