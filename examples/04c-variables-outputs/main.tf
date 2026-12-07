terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

locals {
  final_content = var.append_header ? "# Managed by Terraform\n${var.file_content}" : var.file_content
}

resource "local_file" "output" {
  filename = "${path.module}/${var.file_name}"
  content  = local.final_content
}

output "file_path" {
  value = local_file.output.filename
}

output "file_content" {
  value     = local_file.output.content
  sensitive = true
}
