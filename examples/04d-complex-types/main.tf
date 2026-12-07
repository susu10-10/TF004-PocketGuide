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
  server_list = join(", ", [for s in var.servers : "${s.name} (${s.size})"])
}

resource "local_file" "summary" {
  filename = "${path.module}/servers.txt"
  content  = <<-EOT
  Servers: ${local.server_list}
  Regions: ${join(", ", sort(tolist(var.regions)))}
  EOT
}

output "first_server_name" {
  value = var.servers[0].name
}
