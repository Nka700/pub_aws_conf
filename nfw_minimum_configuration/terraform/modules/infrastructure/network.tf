
############################
# VPC / IGW / Subnets
############################
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.prefix}-vpc"
  }
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${var.prefix}-igw"
  }
}

# 検証EC2用 subnet
# NATなしで外向きインターネット疎通を試すため public IPv4 を付与
resource "aws_subnet" "protected" {
  vpc_id                  = aws_vpc.this.id
  availability_zone       = var.az
  cidr_block              = var.protected_subnet_cidr
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.prefix}-subnet-protected"
  }
}

# NFW 専用 subnet
resource "aws_subnet" "firewall" {
  vpc_id                  = aws_vpc.this.id
  availability_zone       = var.az
  cidr_block              = var.firewall_subnet_cidr
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.prefix}-subnet-firewall"
  }
}

############################
# Security Groups
############################
# EC2:
# - ingress なし
# - egress は HTTPS(443) のみ
resource "aws_security_group" "ec2" {
  name        = "${var.prefix}-sg-ec2"
  description = "EC2 test instance"
  vpc_id      = aws_vpc.this.id

  egress {
    description = "HTTPS only outbound"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.prefix}-sg-ec2"
  }
}

# VPCE:
# EC2からの443のみ受ける
resource "aws_security_group" "vpce" {
  name        = "${var.prefix}-sg-vpce"
  description = "Security group for SSM interface endpoints"
  vpc_id      = aws_vpc.this.id

  ingress {
    description     = "HTTPS from EC2 SG"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.ec2.id]
  }

  egress {
    description = "all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.prefix}-sg-vpce"
  }
}

############################
# VPCE
############################
resource "aws_vpc_endpoint" "ssm" {
  vpc_id              = aws_vpc.this.id
  service_name        = "com.amazonaws.${var.aws_region}.ssm"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.protected.id]
  security_group_ids  = [aws_security_group.vpce.id]
  private_dns_enabled = true

  tags = {
    Name = "${var.prefix}-vpce-ssm"
  }
}

resource "aws_vpc_endpoint" "ssmmessages" {
  vpc_id              = aws_vpc.this.id
  service_name        = "com.amazonaws.${var.aws_region}.ssmmessages"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.protected.id]
  security_group_ids  = [aws_security_group.vpce.id]
  private_dns_enabled = true

  tags = {
    Name = "${var.prefix}-vpce-ssmmessages"
  }
}

resource "aws_vpc_endpoint" "ec2messages" {
  vpc_id              = aws_vpc.this.id
  service_name        = "com.amazonaws.${var.aws_region}.ec2messages"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.protected.id]
  security_group_ids  = [aws_security_group.vpce.id]
  private_dns_enabled = true

  tags = {
    Name = "${var.prefix}-vpce-ec2messages"
  }
}

# S3 Gateway Endpoint
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${var.aws_region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.protected.id]

  tags = {
    Name = "${var.prefix}-vpce-s3"
  }
}

############################
# Routes
############################
locals {
  firewall_endpoint_id = one([
    for s in aws_networkfirewall_firewall.this.firewall_status[0].sync_states :
    s.attachment[0].endpoint_id
    if s.availability_zone == var.az
  ])
}

# protected subnet -> NFW endpoint
resource "aws_route_table" "protected" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${var.prefix}-rt-protected"
  }
}

resource "aws_route" "protected_default_to_nfw" {
  route_table_id         = aws_route_table.protected.id
  destination_cidr_block = "0.0.0.0/0"
  vpc_endpoint_id        = local.firewall_endpoint_id
}

resource "aws_route_table_association" "protected" {
  subnet_id      = aws_subnet.protected.id
  route_table_id = aws_route_table.protected.id
}

# firewall subnet -> IGW
resource "aws_route_table" "firewall" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${var.prefix}-rt-firewall"
  }
}

resource "aws_route" "firewall_default_to_igw" {
  route_table_id         = aws_route_table.firewall.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "firewall" {
  subnet_id      = aws_subnet.firewall.id
  route_table_id = aws_route_table.firewall.id
}

# IGW edge route -> protected subnet 宛の戻り通信も NFW endpoint へ
resource "aws_route_table" "igw_edge" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${var.prefix}-rt-igw-edge"
  }
}

resource "aws_route" "igw_to_protected_via_nfw" {
  route_table_id         = aws_route_table.igw_edge.id
  destination_cidr_block = var.protected_subnet_cidr
  vpc_endpoint_id        = local.firewall_endpoint_id
}

resource "aws_route_table_association" "igw_edge" {
  gateway_id     = aws_internet_gateway.this.id
  route_table_id = aws_route_table.igw_edge.id
}

