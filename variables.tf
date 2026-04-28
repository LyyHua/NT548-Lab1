locals {
    env = "staging"
    region = "ap-east-1"
    zone = "ap-east-1a"

    vpc_cidr = "10.0.0.0/16"
    private_zone_cidr = "10.0.0.0/19"
    public_zone_cidr = "10.0.32.0/19"

    ssh_key = "ec2_entry"
}