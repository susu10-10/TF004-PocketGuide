terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "greeting_file" {
  filename = "${path.module}/greeting.txt"
  content  = "${var.salutation}, ${var.recipient}!\n"
}
