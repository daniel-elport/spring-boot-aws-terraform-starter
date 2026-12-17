variable "name" {
  type = string
}

variable "region" {
  type = string
}

variable "url" {
  description = "What the canary calls."
  type        = string
}

variable "load_balancer" {
  description = "ARN suffix, as CloudWatch dimensions expect it."
  type        = string
}

variable "target_group" {
  description = "ARN suffix, as CloudWatch dimensions expect it."
  type        = string
}

variable "alarm_email" {
  type = string
}

variable "permissions_boundary_arn" {
  type = string
}
