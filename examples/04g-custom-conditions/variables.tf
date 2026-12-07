variable "file_name" {
  description = "Target filename (must be lowercase letters only and end with .txt)."
  type        = string
  default     = "good.txt"

  validation {
    condition     = can(regex("^[a-z]+\\.txt$", var.file_name))
    error_message = "File name must contain only lowercase letters and end with .txt."
  }
}

variable "content_length" {
  description = "Number of random characters to generate."
  type        = number
  default     = 10

  validation {
    condition     = var.content_length >= 4 && var.content_length <= 64
    error_message = "Content length must be between 4 and 64 characters."
  }
}
