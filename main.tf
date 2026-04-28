# ================================
# Data sources
# ================================

data "aws_ami" "ubuntu" {
  most_recent = true

  filter {
    name = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  owners = ["099720109477"] # Canonical
}


# ================================
# VPC
# ================================

resource "aws_vpc" "main" {
  cidr_block = local.vpc_cidr

  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${local.env}-main"
  }
}

# ================================
# Public and private subnets
# ================================

resource "aws_subnet" "private_zone" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = local.private_zone_cidr
  availability_zone = local.zone

  tags = {
    Name = "${local.env}-private-${local.zone}"
  }
}

resource "aws_subnet" "public_zone" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = local.public_zone_cidr
  availability_zone       = local.zone
  map_public_ip_on_launch = true

  tags = {
    Name = "${local.env}-public-${local.zone}"
  }
}

# ================================
# Internet Gateway and NAT Gateway
# ================================

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${local.env}-nat"
  }
}

# It is highly recommended that you manually create a static public IP
# And use it in the NAT gateway. In future if clients ask for webhook or something 
# similar then you can easily provide and whitelist this IP address, otherwise
# it will be created an managed by NAT gateway
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "${local.env}-nat"
  }
}

# Make sure to add NAT gateway in one of the public subnets with a default route 
# to the internet gateway
resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public_zone.id

  tags = {
    Name = "${local.env}-nat"
  }
  depends_on = [aws_internet_gateway.igw]
}

# ================================
# Route tables
# ================================

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0" # Internet
    nat_gateway_id = aws_nat_gateway.nat.id
  }

  tags = {
    Name = "${local.env}-private"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0" # Internet
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "${local.env}-public"
  }
}

resource "aws_route_table_association" "private_zone" {
  subnet_id      = aws_subnet.private_zone.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "public_zone" {
  subnet_id      = aws_subnet.public_zone.id
  route_table_id = aws_route_table.public.id
}

# ================================
# Security groups
# ================================

resource "aws_security_group" "public_sg" {
  vpc_id = aws_vpc.main.id

  ingress {
    from_port = 22
    to_port = 22
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port = -1
    to_port = -1
    protocol = "icmp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${local.env}-public-sg"
  }
}

resource "aws_security_group" "private_sg" {
  vpc_id = aws_vpc.main.id

  ingress {
    from_port = 22
    to_port = 22
    protocol = "tcp"
    cidr_blocks = [aws_subnet.public_zone.cidr_block] # If you have more than one public zone, you can add more cidr blocks here
  }

  ingress {
    from_port = -1
    to_port = -1
    protocol = "icmp"
    cidr_blocks = [aws_subnet.public_zone.cidr_block] # If you have more than one public zone, you can add more cidr blocks here
  }

  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${local.env}-private-sg"
  }
}

# ================================
# EC2 instances
# ================================

resource "aws_instance" "public_ec2" {
  ami = data.aws_ami.ubuntu.id
  instance_type = "t2.micro"
  subnet_id = aws_subnet.public_zone.id
  key_name = local.ssh_key
  vpc_security_group_ids = [aws_security_group.public_sg.id]

  tags = {
    Name = "${local.env}-public"
  }
}

resource "aws_instance" "private_ec2" {
  ami = data.aws_ami.ubuntu.id
  instance_type = "t2.micro"
  subnet_id = aws_subnet.private_zone.id
  key_name = local.ssh_key
  vpc_security_group_ids = [aws_security_group.private_sg.id]

  tags = {
    Name = "${local.env}-private"
  }
}