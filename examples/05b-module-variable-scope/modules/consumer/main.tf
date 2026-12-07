terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "record" {
  filename = "${path.module}/${var.base_name}.txt"
  content  = "Record created for ${var.base_name}\n"
}
