variable "recipient" {
  type        = string
  description = "Name of the person to greet (required because no default is set)."
}

variable "salutation" {
  type        = string
  description = "Greeting word placed before the recipient name."
  default     = "Hello"
}
