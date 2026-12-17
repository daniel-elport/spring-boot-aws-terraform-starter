data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  cidr = "10.0.0.0/16"

  # Two zones: the minimum for a load balancer and for an RDS subnet group.
  zones = { for index, zone in slice(data.aws_availability_zones.available.names, 0, 2) : zone => index }
}

resource "aws_vpc" "this" {
  cidr_block           = local.cidr
  enable_dns_hostnames = true

  tags = { Name = var.name }
}

# Load balancer and tasks. Tasks get a public IP so that no NAT gateway is needed,
# their security group still only accepts traffic from the load balancer.
resource "aws_subnet" "public" {
  for_each = local.zones

  vpc_id            = aws_vpc.this.id
  availability_zone = each.key
  cidr_block        = cidrsubnet(local.cidr, 8, each.value)

  tags = { Name = "${var.name}-public-${each.key}" }
}

# Database only. These subnets have no route to the internet.
resource "aws_subnet" "private" {
  for_each = local.zones

  vpc_id            = aws_vpc.this.id
  availability_zone = each.key
  cidr_block        = cidrsubnet(local.cidr, 8, each.value + 100)

  tags = { Name = "${var.name}-private-${each.key}" }
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = { Name = var.name }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = { Name = "${var.name}-public" }
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# The default group allows everything inside the VPC. Adopting it without rules closes it.
resource "aws_default_security_group" "closed" {
  vpc_id = aws_vpc.this.id
}
