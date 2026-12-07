variable "environment" {
  description = "Deployment environment label used in conditional expressions."
  type        = string
  default     = "dev"
}

variable "servers" {
  description = "List of server definitions transformed with for expressions and templatefile()."
  type = list(object({
    name = string
    size = string
    port = number
  }))
  default = [
    { name = "web", size = "small", port = 80 },
    { name = "db", size = "large", port = 5432 },
    { name = "cache", size = "medium", port = 6379 }
  ]
}
