variable "env" {
  description = "Environment name"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
}

variable "private_zone_cidr" {
  description = "CIDR block for private subnet"
  type        = string
}

variable "public_zone_cidr" {
  description = "CIDR block for public subnet"
  type        = string
}

variable "zone" {
  description = "Availability zone"
  type        = string
}

variable "my_ip" {
  description = "Your IP address for SSH access"
  type = string
}