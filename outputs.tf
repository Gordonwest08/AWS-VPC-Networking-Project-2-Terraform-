output "vpc_id" {
  description = "The created Vpc id"
  value       = try(aws_vpc.main.id, "")

}

output "public_subnets" {
  value       = try(aws_subnet.public[*].id, [])
  description = "The ids of the public subnets"

}

output "private_subnets" {
  value       = try(aws_subnet.private[*].id, [])
  description = "The Ids of the private subnets"

}