output "vpc_id" {
  value = aws_vpc.this.id
}

output "public_subnet_ids" {
  value = [for subnet in aws_subnet.public : subnet.id]

  # Tasks need the route to the internet before they can pull their image.
  depends_on = [aws_route_table_association.public]
}

output "private_subnet_ids" {
  value = [for subnet in aws_subnet.private : subnet.id]
}
