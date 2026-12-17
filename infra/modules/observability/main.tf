locals {
  canary = substr("${var.name}-api", 0, 21)

  # Symptoms a user would notice, not causes. The dashboard is for causes.
  alarms = {
    "canary-failing" = {
      description = "The service does not work from the outside"
      namespace   = "CloudWatchSynthetics"
      metric      = "SuccessPercent"
      dimensions  = { CanaryName = local.canary }
      statistic   = "Average"
      comparison  = "LessThanThreshold"
      threshold   = 90
      period      = 300
      periods     = 2
      missing     = "breaching"
    }
    "server-errors" = {
      description = "Requests fail with a 5xx status"
      namespace   = "AWS/ApplicationELB"
      metric      = "HTTPCode_Target_5XX_Count"
      dimensions  = { LoadBalancer = var.load_balancer }
      statistic   = "Sum"
      comparison  = "GreaterThanThreshold"
      threshold   = 5
      period      = 60
      periods     = 3
      missing     = "notBreaching"
    }
    "latency-p99" = {
      description = "One request in a hundred takes longer than 1.5 seconds"
      namespace   = "AWS/ApplicationELB"
      metric      = "TargetResponseTime"
      dimensions  = { LoadBalancer = var.load_balancer }
      percentile  = "p99"
      comparison  = "GreaterThanThreshold"
      threshold   = 1.5
      period      = 60
      periods     = 3
      missing     = "notBreaching"
    }
    "no-healthy-task" = {
      description = "The load balancer has no task to send requests to"
      namespace   = "AWS/ApplicationELB"
      metric      = "HealthyHostCount"
      dimensions  = { LoadBalancer = var.load_balancer, TargetGroup = var.target_group }
      statistic   = "Maximum"
      comparison  = "LessThanThreshold"
      threshold   = 1
      period      = 60
      periods     = 3
      missing     = "breaching"
    }
  }
}

resource "aws_sns_topic" "alarms" {
  name = "${var.name}-alarms"
}

resource "aws_sns_topic_subscription" "email" {
  count = var.alarm_email == "" ? 0 : 1

  topic_arn = aws_sns_topic.alarms.arn
  protocol  = "email"
  endpoint  = var.alarm_email
}

resource "aws_cloudwatch_metric_alarm" "this" {
  for_each = local.alarms

  alarm_name          = "${var.name}-${each.key}"
  alarm_description   = each.value.description
  namespace           = each.value.namespace
  metric_name         = each.value.metric
  dimensions          = each.value.dimensions
  statistic           = try(each.value.statistic, null)
  extended_statistic  = try(each.value.percentile, null)
  comparison_operator = each.value.comparison
  threshold           = each.value.threshold
  period              = each.value.period
  evaluation_periods  = each.value.periods
  treat_missing_data  = each.value.missing
  alarm_actions       = [aws_sns_topic.alarms.arn]
  ok_actions          = [aws_sns_topic.alarms.arn]
}

resource "aws_cloudwatch_dashboard" "this" {
  dashboard_name = var.name

  dashboard_body = jsonencode({
    widgets = [
      for index, widget in [
        {
          title = "Requests and errors per minute"
          stat  = "Sum"
          metrics = [
            ["AWS/ApplicationELB", "RequestCount", "LoadBalancer", var.load_balancer],
            ["AWS/ApplicationELB", "HTTPCode_Target_5XX_Count", "LoadBalancer", var.load_balancer],
          ]
        },
        {
          title   = "Response time, p99"
          stat    = "p99"
          metrics = [["AWS/ApplicationELB", "TargetResponseTime", "LoadBalancer", var.load_balancer]]
        },
        {
          title = "Service CPU and memory"
          stat  = "Average"
          metrics = [
            ["AWS/ECS", "CPUUtilization", "ServiceName", var.name, "ClusterName", var.name],
            ["AWS/ECS", "MemoryUtilization", "ServiceName", var.name, "ClusterName", var.name],
          ]
        },
        {
          title = "Database connections and CPU"
          stat  = "Average"
          metrics = [
            ["AWS/RDS", "DatabaseConnections", "DBInstanceIdentifier", var.name],
            ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", var.name, { yAxis = "right" }],
          ]
        },
        ] : {
        type       = "metric"
        width      = 12
        height     = 6
        x          = (index % 2) * 12
        y          = floor(index / 2) * 6
        properties = merge(widget, { region = var.region, period = 60, view = "timeSeries" })
      }
    ]
  })
}
