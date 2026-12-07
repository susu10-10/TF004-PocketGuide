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

resource "random_pet" "first" {
  length = 1

  lifecycle {
    create_before_destroy = true
  }
}

# Explicit dependency: waits for random_pet.first to finish creating,
# but does NOT force random_pet.second to be replaced if first changes.
resource "random_pet" "second" {
  length     = 1
  depends_on = [random_pet.first]
}

# Managed resource used as a replacement trigger (change input to "v2" to test).
resource "terraform_data" "release_trigger" {
  input = "v1"
}

resource "local_file" "config" {
  filename = "${path.module}/config.txt"
  content  = "first: ${random_pet.first.id}, second: ${random_pet.second.id}\n"

  lifecycle {
    ignore_changes       = [content]
    replace_triggered_by = [terraform_data.release_trigger]
    # Uncomment prevent_destroy = true during Step 5 of the lab to see Terraform block destroy:
    # prevent_destroy = true
  }
}

output "first_pet" {
  value = random_pet.first.id
}

output "second_pet" {
  value = random_pet.second.id
}

output "config_path" {
  value = local_file.config.filename
}
