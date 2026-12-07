terraform {
  required_version = ">= 1.12.0"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6.0"
    }
  }
}

resource "random_pet" "demo" {}

output "pet_name" {
  value = random_pet.demo.id
}
