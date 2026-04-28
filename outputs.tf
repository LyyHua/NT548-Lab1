# ================================
# Output
# ================================

output "vpc_id" {
  description = "The ID of the created VPC"
  value = aws_vpc.main.id
}

output "public_subnets" {
  description = "List of public subnet IDs"
  value = [aws_subnet.public_zone.id] # If you have more than one public zone, you can add more subnet IDs here
}

output "private_subnets" {
  description = "List of private subnet IDs"
  value = [aws_subnet.private_zone.id] # If you have more than one private zone, you can add more subnet IDs here
}

output "public_ec2_ips" {
  description = "Public IP addresses of EC2 instances in public subnets"
  value = [aws_instance.public_ec2.public_ip] # If you have more than one EC2 instance, you can add more public IPs here
}

output "private_ec2_ips" {
  description = "Private IP addresses of EC2 instances in private subnets"
  value = [aws_instance.private_ec2.private_ip] # If you have more than one EC2 instance, you can add more private IPs here
}

output "nat_gateway_ip" {
  description = "Public IP of the NAT Gateway"
  value = aws_eip.nat.public_ip
}