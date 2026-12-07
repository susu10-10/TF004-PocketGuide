terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }

  # Step 2 of the lab: uncomment this block, then run `terraform init -migrate-state`
  # to simulate migrating from default local state to a new backend path.
  # backend "local" {
  #   path = "remote-state/terraform.tfstate"
  # }
}

resource "local_file" "example" {
  filename = "${path.module}/migration-demo.txt"
  content  = "Tracked in Terraform state before and after backend migration.\n"
}

output "file_path" {
  value = local_file.example.filename
}
