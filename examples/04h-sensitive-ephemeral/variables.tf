variable "sensitive_demo_secret" {
  description = "Demo secret marked sensitive = true (redacted in CLI, still stored in state)."
  type        = string
  sensitive   = true
  default     = "DemoOnly-VisibleInState123"
}

variable "ephemeral_api_token" {
  description = "Demo token marked ephemeral = true (excluded from plan and state)."
  type        = string
  ephemeral   = true
  default     = "DemoOnly-NeverInState456"
}
