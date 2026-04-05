
terraform {
  required_version = "~> 1.10"
  backend "s3" {
    bucket       = "<your-tfstate-bucket>"
    key          = "terraform/nfw-minimum-configuration/poc/terraform.tfstate"
    region       = "ap-northeast-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = var.common_tags
  }
}

module "infrastructure" {
  source = "../../modules/infrastructure"

  common_tags           = var.common_tags
  aws_region            = var.aws_region
  az                    = var.az
  prefix                = var.prefix
  vpc_cidr              = var.vpc_cidr
  protected_subnet_cidr = var.protected_subnet_cidr
  firewall_subnet_cidr  = var.firewall_subnet_cidr
  allow_domains         = var.allow_domains
  instance_type         = var.instance_type
}

