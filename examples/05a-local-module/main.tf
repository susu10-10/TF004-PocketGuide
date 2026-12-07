terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

module "my_greeting" {
  source = "./modules/greeting"

  recipient  = "Terraform Student"
  salutation = "Welcome"
}

output "greeting_file_path" {
  description = "Path exported from the child module and re-exported by the root module."
  value       = module.my_greeting.file_path
}
