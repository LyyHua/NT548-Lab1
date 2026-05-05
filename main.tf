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
# Networking module
# ================================

module "networking" {
  source = "./modules/networking"

  env = local.env
  vpc_cidr = local.vpc_cidr
  private_zone_cidr = local.private_zone_cidr
  public_zone_cidr = local.public_zone_cidr
  zone = local.zone
  my_ip = local.my_ip
}

# ================================
# Compute module
# ================================

module "compute" {
  source = "./modules/compute"

  env = local.env
  public_subnet_id = module.networking.public_subnet_id
  private_subnet_id = module.networking.private_subnet_id
  public_sg_id = module.networking.public_sg_id
  private_sg_id = module.networking.private_sg_id
  ssh_key = local.ssh_key
  ami_id = data.aws_ami.ubuntu.id
}