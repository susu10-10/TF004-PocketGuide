terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

# Managed resource: Terraform creates, updates, and destroys this file
resource "local_file" "greeting" {
  content  = "Hello, Terraform!"
  filename = "${path.module}/greeting.txt"
}

# Data source: read-only lookup referencing the managed file
data "local_file" "read_greeting" {
  filename = local_file.greeting.filename
}

output "file_content" {
  value = data.local_file.read_greeting.content
}
