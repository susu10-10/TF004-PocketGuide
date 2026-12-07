terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "config" {
  filename = "${path.module}/config.txt"
  content  = "Managed configuration file used to practice drift detection and moved blocks.\n"
}

resource "local_file" "legacy_note" {
  filename = "${path.module}/legacy-note.txt"
  content  = "Hand this file off cleanly with a removed block (destroy = false).\n"
}

# Step 5 (moved block exercise): rename local_file.config -> local_file.app_config
# and uncomment the block below before running `terraform plan`:
#
# moved {
#   from = local_file.config
#   to   = local_file.app_config
# }

# Step 6 (removed block exercise, Terraform 1.7+): delete resource "local_file" "legacy_note"
# above and uncomment the block below to stop tracking it without deleting legacy-note.txt:
#
# removed {
#   from = local_file.legacy_note
#   lifecycle {
#     destroy = false
#   }
# }

output "managed_files" {
  value = [
    local_file.config.filename,
    local_file.legacy_note.filename,
  ]
}
