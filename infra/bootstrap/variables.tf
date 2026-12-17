variable "name" {
  description = "Prefix for every resource. Must match the name used for the service."
  type        = string
  default     = "starter"
}

variable "region" {
  description = "AWS region."
  type        = string
  default     = "eu-central-1"
}

variable "github" {
  description = "The repository that may deploy. The README shows how to look up the ids."
  type = object({
    owner         = string
    owner_id      = string
    repository    = string
    repository_id = string
  })
}
