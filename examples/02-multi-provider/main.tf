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
    time = {
      source  = "hashicorp/time"
      version = "~> 0.12"
    }
  }
}

resource "random_pet" "name" {}

resource "time_static" "created_at" {}

resource "local_file" "metadata" {
  content  = "Resource '${random_pet.name.id}' was provisioned at ${time_static.created_at.rfc3339}"
  filename = "${path.module}/metadata.txt"
}

output "metadata_file" {
  value = local_file.metadata.filename
}
