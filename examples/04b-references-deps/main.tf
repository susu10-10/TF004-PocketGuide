terraform {
  required_version = ">= 1.12.0"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "random_pet" "prefix" {
  length = 2
}

resource "local_file" "config" {
  filename = "${path.module}/${random_pet.prefix.id}.cfg"
  content  = "setting=value"
}

resource "local_file" "readme" {
  filename = "${path.module}/README.txt"
  content  = "Configuration file: ${local_file.config.filename}"
}

resource "local_file" "metadata" {
  filename   = "${path.module}/metadata.json"
  content    = jsonencode({ created_by = "Terraform" })
  depends_on = [local_file.readme]
}

output "config_file" {
  value = local_file.config.filename
}
