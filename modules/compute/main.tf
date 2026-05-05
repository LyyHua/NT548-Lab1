# ================================
# EC2 instances
# ================================

resource "aws_instance" "public_ec2" {
  ami           = var.ami_id
  instance_type = "t2.micro"
  subnet_id     = var.public_subnet_id
  key_name      = var.ssh_key
  vpc_security_group_ids = [var.public_sg_id]

  tags = {
    Name = "${var.env}-public"
  }
}

resource "aws_instance" "private_ec2" {
  ami           = var.ami_id
  instance_type = "t2.micro"
  subnet_id     = var.private_subnet_id
  key_name      = var.ssh_key
  vpc_security_group_ids = [var.private_sg_id]

  tags = {
    Name = "${var.env}-private"
  }
}
