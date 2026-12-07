variable "file_name" {
  type        = string
  description = "Name of the local file to create"
  default     = "default.txt"
}

variable "file_content" {
  type        = string
  description = "Content to write into the file (marked sensitive in CLI output)"
  default     = "DemoSecretValue"
  sensitive   = true
}

variable "append_header" {
  type        = bool
  description = "Whether to prepend a standard header line"
  default     = false
}
