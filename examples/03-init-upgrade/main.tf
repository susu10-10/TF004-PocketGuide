terraform {
  required_version = ">= 1.12.0"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6.0"
    }
  }
}

resource "random_id" "token" {
  byte_length = 4
}

output "token_hex" {
  value = random_id.token.hex
}
