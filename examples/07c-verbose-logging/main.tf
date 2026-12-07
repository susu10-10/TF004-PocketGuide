terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "log_demo" {
  filename = "${path.module}/log-test.txt"
  content  = "Created while testing TF_LOG and TF_LOG_PATH.\n"
}

output "demo_file" {
  value = local_file.log_demo.filename
}
