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

resource "random_pet" "demo" {
  length = 2
}

resource "local_file" "log" {
  filename = "${path.module}/${random_pet.demo.id}.log"
  content  = "State inspection log for ${random_pet.demo.id}\n"
}

output "pet_id" {
  value = random_pet.demo.id
}

output "log_file" {
  value = local_file.log.filename
}
