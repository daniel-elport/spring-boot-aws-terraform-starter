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

output "health_monitor_agent" {
  description = "Entry for aws-health-monitor-agent, so that it can watch this service."
  value = {
    alarm_prefix  = "${var.name}-"
    log_group     = module.service.log_group
    load_balancer = module.service.load_balancer_arn_suffix
    ecs_cluster   = var.name
    ecs_service   = var.name
    db_instance   = var.name
  }
}
