# ================================
# Outputs
# ================================

output "public_ec2_ip" {
  description = "Connect to this IP using SSH"
  value       = module.compute.public_ec2_ip
}

output "private_ec2_ip" {
  description = "Ping this private IP from the public instance"
  value       = module.compute.private_ec2_ip
}

output "vpc_id" {
  description = "ID of the created VPC"
  value       = module.networking.vpc_id
}

output "public_subnet_id" {
  description = "ID of the public subnet"
  value       = module.networking.public_subnet_id
}

output "private_subnet_id" {
  description = "ID of the private subnet"
  value       = module.networking.private_subnet_id
}

output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = module.networking.internet_gateway_id
}

output "nat_gateway_id" {
  description = "ID of the NAT Gateway"
  value       = module.networking.nat_gateway_id
}

output "nat_gateway_ip" {
  description = "Public IP of the NAT Gateway"
  value       = module.networking.nat_gateway_ip
}

output "public_route_table_id" {
  description = "ID of the public route table"
  value       = module.networking.public_route_table_id
}

output "private_route_table_id" {
  description = "ID of the private route table"
  value       = module.networking.private_route_table_id
}

output "public_sg_id" {
  description = "ID of the public EC2 security group"
  value       = module.networking.public_sg_id
}

output "private_sg_id" {
  description = "ID of the private EC2 security group"
  value       = module.networking.private_sg_id
}

output "public_ec2_id" {
  description = "ID of the public EC2 instance"
  value       = module.compute.public_ec2_id
}

output "private_ec2_id" {
  description = "ID of the private EC2 instance"
  value       = module.compute.private_ec2_id
}
