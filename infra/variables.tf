variable "name" {
  description = "Prefix for every resource. Must match the name used in bootstrap."
  type        = string
  default     = "starter"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,18}[a-z0-9]$", var.name))
    error_message = "Use 3 to 20 lowercase letters, digits or hyphens, starting with a letter."
  }
}

variable "region" {
  description = "AWS region."
  type        = string
  default     = "eu-central-1"
}

variable "image" {
  description = "Container image including its tag, for example <repository url>:<git sha>."
  type        = string
}

variable "domain" {
  description = "Your domain and its ACM certificate. Without it, the load balancer only speaks HTTP."
  type = object({
    name            = string
    certificate_arn = string
  })
  default = null
}

variable "protect_data" {
  description = "Block deletion of the database and keep a final snapshot. Turn on for anything real."
  type        = bool
  default     = false
}

variable "alarm_email" {
  description = "Receives alarms, empty for none. AWS sends a confirmation mail first."
  type        = string
  default     = ""
}

variable "permissions_boundary_arn" {
  description = "Boundary for all IAM roles. Required when GitHub Actions applies this, see bootstrap."
  type        = string
  default     = null
}
