## VPC and subnets

# IPAM setup for region
resource "aws_vpc_ipam" "main" {
  description = "Main"
  operating_regions {
    region_name = data.aws_region.current.region
  }

  tags = {
    Name = "main"
  }
}

# Main IP pool for region
resource "aws_vpc_ipam_pool" "main" {
  address_family = "ipv4"
  ipam_scope_id  = aws_vpc_ipam.main.private_default_scope_id
  locale         = data.aws_region.current.region

  description = "Main regional IP pool"
  tags = {
    Name = "main"
  }
}

resource "aws_vpc_ipam_pool_cidr" "main" {
  ipam_pool_id = aws_vpc_ipam_pool.main.id
  cidr         = "${var.region_pool_network}/${var.region_pool_netmask}"
}

resource "aws_vpc" "main" {
  # VPC allocates it's CIDR from main pool
  ipv4_ipam_pool_id   = aws_vpc_ipam_pool.main.id
  ipv4_netmask_length = var.vpc_netmask

  depends_on = [aws_vpc_ipam_pool_cidr.main]

  tags = {
    Name = "main"
  }
}

# IP poll for the main VPC for subnet allocation
resource "aws_vpc_ipam_pool" "vpc" {
  address_family      = "ipv4"
  ipam_scope_id       = aws_vpc_ipam.main.private_default_scope_id
  locale              = data.aws_region.current.region
  source_ipam_pool_id = aws_vpc_ipam_pool.main.id

  source_resource {
    resource_id     = aws_vpc.main.id
    resource_owner  = data.aws_caller_identity.current.account_id
    resource_region = data.aws_region.current.region
    resource_type   = "vpc"
  }

  description = "Main VPC subnet pool"
  tags = {
    Name = "vpc"
  }
}

resource "aws_vpc_ipam_pool_cidr" "vpc" {
  ipam_pool_id = aws_vpc_ipam_pool.vpc.id
  cidr         = aws_vpc.main.cidr_block
}

# External subnet for hosts that can be reached directly from internet
resource "aws_subnet" "external" {
  for_each            = toset(data.aws_availability_zones.available.names)
  vpc_id              = aws_vpc.main.id
  ipv4_ipam_pool_id   = aws_vpc_ipam_pool.vpc.id
  ipv4_netmask_length = var.subnet_netmask
  availability_zone   = each.value

  tags = {
    Name = "external-${each.value}"
  }

  depends_on = [
    aws_vpc_ipam_pool_cidr.vpc,
    # Make sure gateway is available before instances can be provisioned
    aws_internet_gateway.main
  ]
}

# Internal subnet for hosts that are not reachable directly from internet
resource "aws_subnet" "internal" {
  for_each            = toset(data.aws_availability_zones.available.names)
  vpc_id              = aws_vpc.main.id
  ipv4_ipam_pool_id   = aws_vpc_ipam_pool.vpc.id
  ipv4_netmask_length = var.subnet_netmask
  availability_zone   = each.value

  tags = {
    Name = "internal-${each.value}"
  }

  depends_on = [
    aws_vpc_ipam_pool_cidr.vpc,
    # Make sure gateway is available before instances can be provisioned
    aws_nat_gateway.main
  ]
}

## External routing

# Internet gateway to provide access to internet for external subnet
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "main"
  }
}

# Routing table for internet reachable subnet
resource "aws_route_table" "external" {
  vpc_id = aws_vpc.main.id

  # Route all non-local traffic via internet gateway
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "external"
  }
}

resource "aws_route_table_association" "external" {
  for_each       = toset(data.aws_availability_zones.available.names)
  subnet_id      = aws_subnet.external[each.key].id
  route_table_id = aws_route_table.external.id
}

## Internal routing

# NAT gateway for internet access from internal subnet instances
# Note: Public IPs are managed automatically as workload expands to AZs
resource "aws_nat_gateway" "main" {
  # Set up NAT gateway in all AZs automatically
  availability_mode = "regional"
  vpc_id            = aws_vpc.main.id

  tags = {
    Name = "main"
  }
}

# Routing table for private subnet accessing internet via NAT gateway
resource "aws_route_table" "internal" {
  vpc_id = aws_vpc.main.id

  # Route all non-local traffic via NAT gateway
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.main.id
  }

  tags = {
    Name = "internal"
  }
}

resource "aws_route_table_association" "internal" {
  for_each       = toset(data.aws_availability_zones.available.names)
  subnet_id      = aws_subnet.internal[each.key].id
  route_table_id = aws_route_table.internal.id
}

## Security Groups

# Egress access to all hosts
resource "aws_security_group" "outband" {
  name        = "outband"
  description = "Allow all outbound traffic"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "outband"
  }
}

resource "aws_vpc_security_group_egress_rule" "outband" {
  security_group_id = aws_security_group.outband.id

  cidr_ipv4   = "0.0.0.0/0" # Any IP
  ip_protocol = "-1"        # All protocols and ports
}

# Allows to access other instances for administration purposes
resource "aws_security_group" "admin_access" {
  name        = "admin_access"
  description = "Allow administration access to instances"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "admin_access"
  }
}

resource "aws_vpc_security_group_egress_rule" "admin_access-ssh" {
  security_group_id = aws_security_group.admin_access.id
  cidr_ipv4         = aws_vpc.main.cidr_block
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
}

# Expose SSH service to admin_access assigned instances or endpoints
resource "aws_security_group" "admin_service_ssh" {
  name        = "admin_service_ssh"
  description = "Allow SSH inbound traffic from admin_access"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "admin_service_ssh"
  }
}

resource "aws_vpc_security_group_ingress_rule" "admin_service_ssh" {
  security_group_id            = aws_security_group.admin_service_ssh.id
  referenced_security_group_id = aws_security_group.admin_access.id
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
}

## Endpoints

# EC2 Instance Connect Endpoint for SSH access to instances
resource "aws_ec2_instance_connect_endpoint" "external" {
  for_each           = toset(slice(sort(data.aws_availability_zones.available.names), 0, var.ec2_connect_endpoints))
  subnet_id          = aws_subnet.external[each.value].id
  security_group_ids = [aws_security_group.admin_access.id]
}
