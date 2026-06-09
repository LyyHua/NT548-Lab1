#!/usr/bin/env bash
set -euo pipefail

REGION="${AWS_REGION:-us-east-1}"
VPC_STACK="${VPC_STACK:-nt548-vpc}"
ROUTING_STACK="${ROUTING_STACK:-nt548-routing}"
EC2_STACK="${EC2_STACK:-nt548-ec2}"

need() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "Missing required command: $1" >&2
    exit 1
  }
}

pass() {
  echo "PASS: $1"
}

fail() {
  echo "FAIL: $1" >&2
  exit 1
}

assert_eq() {
  local name="$1"
  local expected="$2"
  local actual="$3"
  [[ "$actual" == "$expected" ]] && pass "$name" || fail "$name expected '$expected' but got '$actual'"
}

assert_nonempty() {
  local name="$1"
  local value="$2"
  [[ -n "$value" && "$value" != "None" && "$value" != "null" ]] && pass "$name" || fail "$name is empty"
}

stack_output() {
  aws cloudformation describe-stacks \
    --region "$REGION" \
    --stack-name "$1" \
    --query "Stacks[0].Outputs[?OutputKey=='$2'].OutputValue | [0]" \
    --output text
}

need aws
need jq

vpc_id="$(stack_output "$VPC_STACK" VpcId)"
public_subnet_id="$(stack_output "$VPC_STACK" PublicSubnetId)"
private_subnet_id="$(stack_output "$VPC_STACK" PrivateSubnetId)"
internet_gateway_id="$(stack_output "$VPC_STACK" InternetGatewayId)"
nat_gateway_id="$(stack_output "$ROUTING_STACK" NatGatewayId)"
public_route_table_id="$(stack_output "$ROUTING_STACK" PublicRouteTableId)"
private_route_table_id="$(stack_output "$ROUTING_STACK" PrivateRouteTableId)"
public_sg_id="$(stack_output "$EC2_STACK" PublicEC2SecurityGroupId)"
private_sg_id="$(stack_output "$EC2_STACK" PrivateEC2SecurityGroupId)"
public_ec2_id="$(stack_output "$EC2_STACK" PublicInstanceId)"
private_ec2_id="$(stack_output "$EC2_STACK" PrivateInstanceId)"

assert_nonempty "CloudFormation output VpcId" "$vpc_id"
assert_nonempty "CloudFormation output PublicSubnetId" "$public_subnet_id"
assert_nonempty "CloudFormation output PrivateSubnetId" "$private_subnet_id"

vpc_cidr="$(aws ec2 describe-vpcs --region "$REGION" --vpc-ids "$vpc_id" --query 'Vpcs[0].CidrBlock' --output text)"
assert_eq "VPC CIDR" "10.0.0.0/16" "$vpc_cidr"

dns_support="$(aws ec2 describe-vpc-attribute --region "$REGION" --vpc-id "$vpc_id" --attribute enableDnsSupport --query 'EnableDnsSupport.Value' --output text)"
dns_hostnames="$(aws ec2 describe-vpc-attribute --region "$REGION" --vpc-id "$vpc_id" --attribute enableDnsHostnames --query 'EnableDnsHostnames.Value' --output text)"
assert_eq "VPC DNS support enabled" "True" "$dns_support"
assert_eq "VPC DNS hostnames enabled" "True" "$dns_hostnames"

public_map="$(aws ec2 describe-subnets --region "$REGION" --subnet-ids "$public_subnet_id" --query 'Subnets[0].MapPublicIpOnLaunch' --output text)"
private_map="$(aws ec2 describe-subnets --region "$REGION" --subnet-ids "$private_subnet_id" --query 'Subnets[0].MapPublicIpOnLaunch' --output text)"
assert_eq "Public subnet maps public IP on launch" "True" "$public_map"
assert_eq "Private subnet does not map public IP on launch" "False" "$private_map"

igw_state="$(aws ec2 describe-internet-gateways --region "$REGION" --internet-gateway-ids "$internet_gateway_id" --query "InternetGateways[0].Attachments[?VpcId=='$vpc_id'].State | [0]" --output text)"
assert_eq "Internet Gateway attached to VPC" "available" "$igw_state"

nat_state="$(aws ec2 describe-nat-gateways --region "$REGION" --nat-gateway-ids "$nat_gateway_id" --query 'NatGateways[0].State' --output text)"
nat_subnet="$(aws ec2 describe-nat-gateways --region "$REGION" --nat-gateway-ids "$nat_gateway_id" --query 'NatGateways[0].SubnetId' --output text)"
assert_eq "NAT Gateway available" "available" "$nat_state"
assert_eq "NAT Gateway is in public subnet" "$public_subnet_id" "$nat_subnet"

public_route_target="$(aws ec2 describe-route-tables --region "$REGION" --route-table-ids "$public_route_table_id" --query "RouteTables[0].Routes[?DestinationCidrBlock=='0.0.0.0/0'].GatewayId | [0]" --output text)"
private_route_target="$(aws ec2 describe-route-tables --region "$REGION" --route-table-ids "$private_route_table_id" --query "RouteTables[0].Routes[?DestinationCidrBlock=='0.0.0.0/0'].NatGatewayId | [0]" --output text)"
assert_eq "Public route table sends default route to IGW" "$internet_gateway_id" "$public_route_target"
assert_eq "Private route table sends default route to NAT Gateway" "$nat_gateway_id" "$private_route_target"

public_assoc="$(aws ec2 describe-route-tables --region "$REGION" --route-table-ids "$public_route_table_id" --query "RouteTables[0].Associations[?SubnetId=='$public_subnet_id'].SubnetId | [0]" --output text)"
private_assoc="$(aws ec2 describe-route-tables --region "$REGION" --route-table-ids "$private_route_table_id" --query "RouteTables[0].Associations[?SubnetId=='$private_subnet_id'].SubnetId | [0]" --output text)"
assert_eq "Public subnet associated with public route table" "$public_subnet_id" "$public_assoc"
assert_eq "Private subnet associated with private route table" "$private_subnet_id" "$private_assoc"

public_ssh_sources="$(aws ec2 describe-security-groups --region "$REGION" --group-ids "$public_sg_id" --query "SecurityGroups[0].IpPermissions[?IpProtocol=='tcp' && FromPort==\`22\` && ToPort==\`22\`].IpRanges[].CidrIp" --output text)"
assert_nonempty "Public SG allows SSH from configured CIDR" "$public_ssh_sources"

private_ssh_source_sg="$(aws ec2 describe-security-groups --region "$REGION" --group-ids "$private_sg_id" --query "SecurityGroups[0].IpPermissions[?IpProtocol=='tcp' && FromPort==\`22\` && ToPort==\`22\`].UserIdGroupPairs[].GroupId" --output text)"
assert_eq "Private SG allows SSH only from public SG" "$public_sg_id" "$private_ssh_source_sg"

private_open_world="$(aws ec2 describe-security-groups --region "$REGION" --group-ids "$private_sg_id" --output json | jq -r '[.SecurityGroups[0].IpPermissions[].IpRanges[]?.CidrIp] | index("0.0.0.0/0") | if . == null then "False" else "True" end')"
assert_eq "Private SG has no 0.0.0.0/0 ingress" "False" "$private_open_world"

public_instance_subnet="$(aws ec2 describe-instances --region "$REGION" --instance-ids "$public_ec2_id" --query 'Reservations[0].Instances[0].SubnetId' --output text)"
private_instance_subnet="$(aws ec2 describe-instances --region "$REGION" --instance-ids "$private_ec2_id" --query 'Reservations[0].Instances[0].SubnetId' --output text)"
private_public_ip="$(aws ec2 describe-instances --region "$REGION" --instance-ids "$private_ec2_id" --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)"
assert_eq "Public EC2 is in public subnet" "$public_subnet_id" "$public_instance_subnet"
assert_eq "Private EC2 is in private subnet" "$private_subnet_id" "$private_instance_subnet"
assert_eq "Private EC2 has no public IP" "None" "$private_public_ip"

echo "All CloudFormation deployment checks passed."
