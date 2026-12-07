terraform {
  required_version = ">= 1.12.0"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

module "producer" {
  source = "./modules/producer"
}

module "consumer" {
  source    = "./modules/consumer"
  base_name = module.producer.pet_name
}

output "generated_record_path" {
  description = "File created by consumer using the value routed through the root module."
  value       = module.consumer.record_path
}
