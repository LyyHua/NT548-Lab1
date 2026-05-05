locals {
    env = "staging"
    region = "us-east-1" # Becase AWS Learner Lab - Who would have guess 
    zone = "us-east-1a" # Same as above

    # Supposedly if you have 2 AZs, you can split the private and public zones into 2 /19 CIDR blocks with a 32 jump
    # but for simplicity, we will just use 1 /18 CIDR block for each zone
    vpc_cidr = "10.0.0.0/16"
    private_zone_cidr = "10.0.0.0/18" # 10.0.0.0 to 10.0.63.255
    public_zone_cidr = "10.0.64.0/18" # 10.0.64.0 to 10.0.127.255

    my_ip = "112.197.35.188/32"
    ssh_key = "vockey" // Because AWS Learner Lab - Now that's weird
}