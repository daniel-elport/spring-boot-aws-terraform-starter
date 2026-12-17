# Runs against a mocked provider: no AWS account, no cost, a few seconds.

mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = { names = ["eu-central-1a", "eu-central-1b", "eu-central-1c"] }
  }

  mock_data "aws_iam_policy_document" {
    defaults = { json = "{}" }
  }

  mock_resource "aws_db_instance" {
    defaults = {
      address            = "starter.db.internal"
      master_user_secret = [{ secret_arn = "arn:aws:secretsmanager:eu-central-1:123456789012:secret:rds!db-1" }]
    }
  }

  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::123456789012:role/starter" }
  }

  mock_resource "aws_lb" {
    defaults = {
      arn      = "arn:aws:elasticloadbalancing:eu-central-1:123456789012:loadbalancer/app/starter/1"
      dns_name = "starter.elb.example.com"
    }
  }

  mock_resource "aws_lb_target_group" {
    defaults = { arn = "arn:aws:elasticloadbalancing:eu-central-1:123456789012:targetgroup/starter/1" }
  }

  mock_resource "aws_ecs_task_definition" {
    defaults = { arn = "arn:aws:ecs:eu-central-1:123456789012:task-definition/starter:1" }
  }

  mock_resource "aws_sns_topic" {
    defaults = { arn = "arn:aws:sns:eu-central-1:123456789012:starter-alarms" }
  }
}

variables {
  image = "registry.example.com/starter:abc123"
}

run "database_is_private" {
  module {
    source = "./modules/database"
  }

  variables {
    name                     = "starter"
    vpc_id                   = "vpc-1"
    subnet_ids               = ["subnet-1", "subnet-2"]
    client_security_group_id = "sg-service"
    protect_data             = false
  }

  assert {
    condition     = !aws_db_instance.this.publicly_accessible && aws_db_instance.this.storage_encrypted
    error_message = "The database must be private and encrypted."
  }

  assert {
    condition     = aws_db_instance.this.manage_master_user_password && aws_db_instance.this.password == null
    error_message = "The password must be managed by RDS and stay out of the state."
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.from_service.referenced_security_group_id == "sg-service"
    error_message = "Only the service may connect."
  }
}

run "protected_database_keeps_its_data" {
  module {
    source = "./modules/database"
  }

  variables {
    name                     = "starter"
    vpc_id                   = "vpc-1"
    subnet_ids               = ["subnet-1", "subnet-2"]
    client_security_group_id = "sg-service"
    protect_data             = true
  }

  assert {
    condition     = aws_db_instance.this.deletion_protection && !aws_db_instance.this.skip_final_snapshot
    error_message = "protect_data must block deletion and keep a snapshot."
  }
}

run "service_without_domain" {
  module {
    source = "./modules/service"
  }

  variables {
    name                     = "starter"
    region                   = "eu-central-1"
    vpc_id                   = "vpc-1"
    subnet_ids               = ["subnet-1", "subnet-2"]
    domain                   = null
    permissions_boundary_arn = null
    database                 = { host = "db", name = "starter", secret_arn = "arn:aws:secretsmanager:eu-central-1:1:secret:a" }
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.from_load_balancer.cidr_ipv4 == null
    error_message = "Tasks have public IPs, so they must accept traffic from the load balancer only."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.this.container_definitions)[0].readonlyRootFilesystem
    error_message = "The container filesystem must be read-only."
  }

  assert {
    condition     = aws_lb_listener.http.default_action[0].type == "forward" && output.url == "http://starter.elb.example.com"
    error_message = "Without a domain, port 80 serves the application."
  }
}

run "service_with_domain_redirects_to_https" {
  module {
    source = "./modules/service"
  }

  variables {
    name                     = "starter"
    region                   = "eu-central-1"
    vpc_id                   = "vpc-1"
    subnet_ids               = ["subnet-1", "subnet-2"]
    domain                   = { name = "api.example.com", certificate_arn = "arn:aws:acm:eu-central-1:123456789012:certificate/1" }
    permissions_boundary_arn = null
    database                 = { host = "db", name = "starter", secret_arn = "arn:aws:secretsmanager:eu-central-1:1:secret:a" }
  }

  assert {
    condition     = aws_lb_listener.http.default_action[0].type == "redirect" && length(aws_lb_listener.https) == 1
    error_message = "With a domain, plain HTTP must redirect."
  }

  assert {
    condition     = output.url == "https://api.example.com"
    error_message = "The URL must use the domain the certificate is issued for."
  }
}

run "everything_fits_together" {
  assert {
    condition     = output.url == "http://starter.elb.example.com"
    error_message = "The stack must expose the load balancer."
  }
}
