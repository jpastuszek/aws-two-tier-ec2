# IP pools for VPC
resource "aws_vpc_ipam" "main" {
  description = "Main"
  operating_regions {
    region_name = data.aws_region.current.region
  }

  tags = {
    Name = "main"
  }
}

# Main region IP pool
resource "aws_vpc_ipam_pool" "main" {
  address_family = "ipv4"
  ipam_scope_id  = aws_vpc_ipam.main.private_default_scope_id
  locale         = data.aws_region.current.region

  description = "Main regional IP pool"
  tags = {
    Name = "main"
  }
}

# Allow for 16 regions and 16 networks in each with current region at 10.0/12
# TODO: Consider addyng region network mappings for planned regions
resource "aws_vpc_ipam_pool_cidr" "main" {
  ipam_pool_id = aws_vpc_ipam_pool.main.id
  cidr         = "10.0.0.0/12"
}

resource "aws_vpc" "main" {
  ipv4_ipam_pool_id   = aws_vpc_ipam_pool.main.id
  ipv4_netmask_length = 16

  depends_on = [aws_vpc_ipam_pool_cidr.main]

  tags = {
    Name = "main"
  }
}

# IP poll for the main VPC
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
# Using /21 subnets for 32 subnets and 2k hosts each
resource "aws_subnet" "external" {
  for_each            = toset(data.aws_availability_zones.available.names)
  vpc_id              = aws_vpc.main.id
  ipv4_ipam_pool_id   = aws_vpc_ipam_pool.vpc.id
  ipv4_netmask_length = 21
  availability_zone   = each.value

  tags = {
    Name = "external-${each.value}"
  }

  depends_on = [aws_vpc_ipam_pool_cidr.vpc]
}

# Internal subnet for hosts that are not reachable directly from internet
resource "aws_subnet" "internal" {
  for_each            = toset(data.aws_availability_zones.available.names)
  vpc_id              = aws_vpc.main.id
  ipv4_ipam_pool_id   = aws_vpc_ipam_pool.vpc.id
  ipv4_netmask_length = 21
  availability_zone   = each.value

  tags = {
    Name = "internal-${each.value}"
  }

  depends_on = [aws_vpc_ipam_pool_cidr.vpc]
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
# Note: Public IPs are managed automatically as workload expands
resource "aws_nat_gateway" "main" {
  # Set up NAT gateway in all AZs automatically
  availability_mode = "regional"
  vpc_id            = aws_vpc.main.id

  tags = {
    Name = "main"
  }
}

# Routing table for private subnet accessing internat via NAT gateway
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

# Access to the internet
resource "aws_security_group" "outband" {
  name        = "outband"
  description = "Allow all outbound traffic"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "outband"
  }
}

resource "aws_vpc_security_group_egress_rule" "outband-ipv4" {
  security_group_id = aws_security_group.outband.id

  cidr_ipv4   = "0.0.0.0/0" # Any IP
  ip_protocol = "-1"        # All protocols and ports
}

## Internall access

# Access to instances for administraiton puposes
resource "aws_security_group" "admin_access" {
  name        = "admin_access"
  description = "Allow administration access to instances"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "admin_access"
  }
}

# Allow access to VPC network
resource "aws_vpc_security_group_egress_rule" "admin_access-ssh_ipv4" {
  security_group_id = aws_security_group.admin_access.id
  cidr_ipv4         = aws_vpc.main.cidr_block
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
}

# SSH access
resource "aws_security_group" "admin_service_ssh" {
  name        = "admin_service_ssh"
  description = "Allow SSH inbound traffic from admin_access"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "admin_service_ssh"
  }
}

resource "aws_vpc_security_group_ingress_rule" "admin_service_ssh-ipv4" {
  security_group_id            = aws_security_group.admin_service_ssh.id
  referenced_security_group_id = aws_security_group.admin_access.id
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
}

# Endpoints

# EC2 Instance Connect Endpoint for SSH access to instances
resource "aws_ec2_instance_connect_endpoint" "external" {
  # Set up only one due to low quota on free account
  for_each           = toset(slice(sort(data.aws_availability_zones.available.names), 0, 1))
  subnet_id          = aws_subnet.external[each.value].id
  security_group_ids = [aws_security_group.admin_access.id]
}
