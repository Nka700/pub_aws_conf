############################
# Variables
############################

variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "ap-northeast-1"
}

variable "az" {
  type    = string
  default = "ap-northeast-1a"
}

variable "common_tags" {
  description = "Common tags to apply to all resources"
  type        = map(string)
  default = {
    Environment = "poc"
    Cost        = "nfwminconf"
  }
}

variable "prefix" {
  type    = string
  default = "nfwminconf"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.2.0.0/16"
}

variable "protected_subnet_cidr" {
  type    = string
  default = "10.2.1.0/24"
}

variable "firewall_subnet_cidr" {
  type    = string
  default = "10.2.2.0/24"
}

variable "allow_domains" {
  description = "HTTPS domain to be allowed in the NFW. leading dot means wildcard domain."
  type        = list(string)
  default = [
    ".amazonaws.com",
    ".github.com",
    ".docker.io",
    ".docker.com",
    ".cloudflarestorage.com"
  ]
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.medium"
}

