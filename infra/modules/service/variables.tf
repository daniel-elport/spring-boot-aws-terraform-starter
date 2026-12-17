variable "name" {
  type = string
}

variable "region" {
  type = string
}

variable "image" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "domain" {
  type = object({
    name            = string
    certificate_arn = string
  })
}

variable "permissions_boundary_arn" {
  type = string
}

variable "database" {
  type = object({
    host       = string
    name       = string
    secret_arn = string
  })
}
