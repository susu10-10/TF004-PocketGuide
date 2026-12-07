terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

locals {
  common_suffix = "v2"
}

module "documents" {
  source   = "./modules/named_file"
  for_each = toset(["alpha", "beta", "gamma"])

  file_name = each.key
  suffix    = local.common_suffix
}

output "created_files" {
  description = "Map of module instance keys to their exported file paths."
  value       = { for k, m in module.documents : k => m.file_path }
}
