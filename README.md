# NT548 Practice Lab 01

This project deploys AWS infrastructure with Terraform and CloudFormation.

- 1 VPC with CIDR `10.0.0.0/16`
- 1 public subnet with CIDR `10.0.64.0/18`
- 1 private subnet with CIDR `10.0.0.0/18`
- Internet Gateway for the public subnet
- NAT Gateway in the public subnet for outbound Internet access from the private subnet
- Public EC2 instance as a bastion host
- Private EC2 instance accessible only through the public EC2 instance
- Security groups that restrict SSH access to the required sources

## Prerequisites

- Terraform
- AWS CLI
- AWS credentials from AWS Academy Learner Lab or another AWS account
- Existing EC2 key pair named `vockey`, or update `ssh_key` in `variables.tf`
- Your current public IP in CIDR format, for example `112.197.35.188/32`

Export AWS credentials before running Terraform or CloudFormation:

```bash
export AWS_ACCESS_KEY_ID="..."
export AWS_SECRET_ACCESS_KEY="..."
export AWS_SESSION_TOKEN="..."
aws sts get-caller-identity
```

## Terraform

Update values in `variables.tf` if needed:

- `region`: default `us-east-1` (because of aws academy lab region restriction)
- `zone`: default `us-east-1a` (same reason as above)
- `my_ip`: your public IP in `x.x.x.x/32` format
- `ssh_key`: existing AWS key pair name, default `vockey`

Run:

```bash
terraform init
terraform validate
terraform plan
terraform apply
terraform output
```

SSH to the public EC2 instance:

```bash
chmod 400 labsuser.pem
ssh -i labsuser.pem ubuntu@$(terraform output -raw public_ec2_ip)
```

SSH to the private EC2 instance through the public EC2 instance using ProxyJump:

```bash
PUBLIC_IP=$(terraform output -raw public_ec2_ip)
PRIVATE_IP=$(terraform output -raw private_ec2_ip)
ssh -i labsuser.pem -o IdentitiesOnly=yes -J ubuntu@$PUBLIC_IP ubuntu@$PRIVATE_IP
```

If you are already inside the public EC2 instance and want to SSH onward to the private EC2 instance, start the SSH agent on your local machine first. Do not run `ssh-add labsuser.pem` inside the EC2 instance, because the key file is only on your local machine.

On your local machine:

```bash
eval "$(ssh-agent -s)"
ssh-add labsuser.pem
PUBLIC_IP=$(terraform output -raw public_ec2_ip)
PRIVATE_IP=$(terraform output -raw private_ec2_ip)
ssh -A -i labsuser.pem ubuntu@$PUBLIC_IP
```

Inside the public EC2 instance:

```bash
ssh ubuntu@<PRIVATE_IP>
```

Run the Terraform deployment test after `terraform apply`:

```bash
./tests/test_terraform_deployment.sh
```

Destroy Terraform resources:

```bash
terraform destroy
```

## CloudFormation Modules

The `cloudformation/` directory contains three module-style templates:

- `vpc.yaml`: VPC, public subnet, private subnet, Internet Gateway, default security group.
- `routing.yaml`: Elastic IP, NAT Gateway, public/private route tables, and subnet associations.
- `ec2.yaml`: public EC2, private EC2, public/private EC2 security groups.

Deploy the stacks in this order. Use the same `ExportPrefix` value for all three stacks:

```bash
aws cloudformation deploy \
  --region us-east-1 \
  --stack-name nt548-vpc \
  --template-file cloudformation/vpc.yaml \
  --parameter-overrides ExportPrefix=nt548-lab Environment=staging

aws cloudformation deploy \
  --region us-east-1 \
  --stack-name nt548-routing \
  --template-file cloudformation/routing.yaml \
  --parameter-overrides ExportPrefix=nt548-lab Environment=staging

aws cloudformation deploy \
  --region us-east-1 \
  --stack-name nt548-ec2 \
  --template-file cloudformation/ec2.yaml \
  --parameter-overrides \
    ExportPrefix=nt548-lab \
    Environment=staging \
    KeyName=vockey \
    AllowedSshCidr=YOUR_PUBLIC_IP/32
```

Show EC2 stack outputs:

```bash
aws cloudformation describe-stacks \
  --region us-east-1 \
  --stack-name nt548-ec2 \
  --query 'Stacks[0].Outputs'
```

Run the CloudFormation deployment test:

```bash
AWS_REGION=us-east-1 ./tests/test_cloudformation_deployment.sh
```

Delete the stacks in reverse order:

```bash
aws cloudformation delete-stack --region us-east-1 --stack-name nt548-ec2
aws cloudformation delete-stack --region us-east-1 --stack-name nt548-routing
aws cloudformation delete-stack --region us-east-1 --stack-name nt548-vpc
```

## Single-File CloudFormation Template

If you want to deploy everything with one template, use `big_ass_cloudformation.yaml`:

```bash
aws cloudformation deploy \
  --region us-east-1 \
  --stack-name nt548-all \
  --template-file big_ass_cloudformation.yaml \
  --parameter-overrides \
    Environment=staging \
    KeyName=vockey \
    AllowedSshCidr=YOUR_PUBLIC_IP/32
```

Run the CloudFormation test against the single stack:

```bash
AWS_REGION=us-east-1 \
VPC_STACK=nt548-all \
ROUTING_STACK=nt548-all \
EC2_STACK=nt548-all \
./tests/test_cloudformation_deployment.sh
```
