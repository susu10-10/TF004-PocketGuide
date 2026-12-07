terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "formatted" {
  content  = "Clean formatting and valid syntax."
  filename = "${path.module}/formatted.txt"
}

output "formatted_path" {
  value = local_file.formatted.filename
}
