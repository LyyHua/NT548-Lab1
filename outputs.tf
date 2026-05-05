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