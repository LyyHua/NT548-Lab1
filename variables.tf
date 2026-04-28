locals {
    env = "staging"
    region = "ap-east-1"
    zone = "ap-east-1a"

    # Supposedly if you have 2 AZs, you can split the private and public zones into 2 /19 CIDR blocks with a 32 jump
    # but for simplicity, we will just use 1 /18 CIDR block for each zone
    vpc_cidr = "10.0.0.0/16"
    private_zone_cidr = "10.0.0.0/18" # 10.0.0.0 to 10.0.63.255
    public_zone_cidr = "10.0.64.0/18" # 10.0.64.0 to 10.0.127.255

    ssh_key = "ec2_entry"
}