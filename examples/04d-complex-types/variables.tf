variable "servers" {
  type = list(object({
    name = string
    size = string
    tags = optional(map(string), {})
  }))
  description = "List of server definitions using structural object types and optional attributes"
  default = [
    { name = "web", size = "small" },
    { name = "db", size = "large", tags = { backup = "true" } }
  ]
}

variable "regions" {
  type        = set(string)
  description = "Unique set of target regions"
  default     = ["us-east-1", "us-west-2"]
}
