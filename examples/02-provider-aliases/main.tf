terraform {
  required_version = ">= 1.12.0"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

# Default provider configuration (no alias)
provider "random" {}

# Aliased provider configuration
provider "random" {
  alias = "pet_only"
}

resource "random_string" "default_example" {
  length = 6
  # Uses the default provider implicitly
}

resource "random_pet" "aliased_example" {
  provider = random.pet_only
}

output "default_string" {
  value = random_string.default_example.result
}

output "aliased_pet" {
  value = random_pet.aliased_example.id
}
