output "url" {
  description = "Where the service answers."
  value       = module.service.url
}

output "load_balancer" {
  description = "Point a CNAME from your domain here."
  value       = module.service.load_balancer_dns_name
}

output "dashboard" {
  description = "CloudWatch dashboard."
  value       = module.observability.dashboard_url
}

output "log_group" {
  description = "Log group of the service."
  value       = module.service.log_group
}

output "name" {
  description = "Name of the ECS cluster and service."
  value       = var.name
}
