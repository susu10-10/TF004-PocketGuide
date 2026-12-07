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

provider "random" {}
provider "local" {}

resource "random_pet" "server_name" {
  length    = 2
  separator = "-"
}

resource "local_file" "inventory" {
  content  = "Server name is: ${random_pet.server_name.id}"
  filename = "${path.module}/inventory.txt"
}

output "pet_name" {
  value = random_pet.server_name.id
}
