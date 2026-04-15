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
