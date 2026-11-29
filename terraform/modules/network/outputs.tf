output "vpc_id" {
  value = aws_vpc.this.id
}

output "vpc_cidr" {
  value = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  value = aws_subnet.private[*].id
  # Wait for the NAT route: VMs and nodes download things the moment they boot.
  depends_on = [aws_route.private_nat, aws_route_table_association.private]
}

output "private_subnet_cidrs" {
  value = aws_subnet.private[*].cidr_block
}
