############################
# Variables
############################

variable "aws_region" {
  type        = string
}

variable "az" {
  type    = string
}

variable "common_tags" {
  type        = map(string)
}

variable "prefix" {
  type    = string
}

variable "vpc_cidr" {
  type        = string
}

variable "protected_subnet_cidr" {
  type    = string
}

variable "firewall_subnet_cidr" {
  type    = string
}

variable "allow_domains" {
  type        = list(string)
}

variable "instance_type" {
  type        = string
}


