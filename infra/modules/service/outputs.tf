output "url" {
  value = local.https ? "https://${var.domain.name}" : "http://${aws_lb.this.dns_name}"
}

output "security_group_id" {
  value = aws_security_group.task.id
}

output "load_balancer_arn_suffix" {
  value = aws_lb.this.arn_suffix
}

output "target_group_arn_suffix" {
  value = aws_lb_target_group.this.arn_suffix
}

output "log_group" {
  value = aws_cloudwatch_log_group.this.name
}

output "load_balancer_dns_name" {
  value = aws_lb.this.dns_name
}
