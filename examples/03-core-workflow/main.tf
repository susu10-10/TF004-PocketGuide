terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

resource "random_pet" "release" {
  length = 2
}

resource "local_file" "notes" {
  content  = "Release ${random_pet.release.id}: version 1"
  filename = "${path.module}/workflow_notes.txt"
}

output "release_name" {
  description = "Generated release identifier"
  value       = random_pet.release.id
}

output "notes_path" {
  description = "Path to the managed notes file"
  value       = local_file.notes.filename
}
