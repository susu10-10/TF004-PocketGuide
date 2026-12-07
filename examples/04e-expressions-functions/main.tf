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
  # Conditional expression
  tier = var.environment == "prod" ? "production-grade" : "sandbox"

  # For expression with filter (list output)
  large_servers = [for s in var.servers : s.name if s.size == "large"]

  # For expression building a map suitable for for_each
  server_map = { for s in var.servers : s.name => s }

  # String and collection functions
  server_names_upper = join(", ", [for s in var.servers : upper(s.name)])

  # Map merge example
  base_tags  = { managed_by = "terraform", env = var.environment }
  extra_tags = { tier = local.tier }
  all_tags   = merge(local.base_tags, local.extra_tags)
}

# for_each creates one file per server, keyed by stable server name
resource "local_file" "server_card" {
  for_each = local.server_map

  filename = "${path.module}/generated-server-${each.key}.txt"
  content  = "Server: ${each.value.name}\nSize: ${each.value.size}\nPort: ${each.value.port}\n"
}

# templatefile() renders an external template with variables and directives
resource "local_file" "report" {
  filename = "${path.module}/report.txt"
  content = templatefile("${path.module}/template.tpl", {
    environment = var.environment
    tier        = local.tier
    servers     = var.servers
  })
}

output "large_servers" {
  description = "Filtered list of servers whose size is large."
  value       = local.large_servers
}

output "all_server_names_uppercase" {
  description = "Comma-separated uppercase server names."
  value       = local.server_names_upper
}

output "server_card_paths" {
  description = "Map of server names to generated file paths using values() and splat."
  value       = values(local_file.server_card)[*].filename
}

output "merged_tags" {
  description = "Result of merge() combining base and extra tag maps."
  value       = local.all_tags
}

output "rendered_on_date" {
  description = "Example of formatdate() with timestamp() kept in an output to avoid noisy resource diffs."
  value       = formatdate("YYYY-MM-DD", timestamp())
}
