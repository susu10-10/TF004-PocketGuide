terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "this" {
  filename = "${path.module}/${var.file_name}_${var.suffix}.txt"
  content  = "File created by module instance for ${var.file_name}.\n"
}
