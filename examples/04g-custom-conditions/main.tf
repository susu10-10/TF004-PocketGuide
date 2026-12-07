terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

resource "random_string" "generator" {
  length  = var.content_length
  special = false
}

resource "local_file" "data" {
  filename = "${path.module}/${var.file_name}"
  content  = random_string.generator.result

  lifecycle {
    precondition {
      condition     = var.file_name != "reserved.txt"
      error_message = "The filename reserved.txt is blocked by a resource precondition."
    }

    postcondition {
      condition     = length(self.content) == var.content_length
      error_message = "Generated content length must equal ${var.content_length}."
    }
  }
}

output "generated_file" {
  description = "Path of the generated file, guarded by an output precondition."
  value       = local_file.data.filename

  precondition {
    condition     = endswith(local_file.data.filename, ".txt")
    error_message = "Output path must point to a .txt file."
  }
}

# Non-blocking infrastructure assertion (produces a warning, not an error, if it fails)
check "file_content_matches" {
  data "local_file" "check" {
    filename = local_file.data.filename
  }

  assert {
    condition     = length(data.local_file.check.content) == var.content_length
    error_message = "Expected ${local_file.data.filename} to exist with ${var.content_length} characters."
  }
}
