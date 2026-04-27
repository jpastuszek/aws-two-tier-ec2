variable "region_pool_network" {
  description = "Network address for current region"
  type        = string
  validation {
    condition     = can(cidrnetmask("${var.region_pool_network}/${var.region_pool_netmask}"))
    error_message = "Must be a valid network address (e.g., 10.0.0.0)"
  }

  # Use the biggest RFC-1918 block
  default = "10.0.0.0"
}

variable "region_pool_netmask" {
  description = "Netmask length for region IP pool"
  type        = number
  validation {
    condition     = var.region_pool_netmask >= 8 && var.region_pool_netmask < 32
    error_message = "region netmask too short or too long"
  }

  # Allow for 16 regions and 16 networks in each region
  default = 12
}

variable "vpc_netmask" {
  description = "Netmask length for main VPC network"
  type        = number
  validation {
    # VPC allows minimum 16 bit of netmask
    condition     = var.vpc_netmask >= 16 && var.vpc_netmask < 24 && var.vpc_netmask >= var.region_pool_netmask
    error_message = "VPC netmask too short or too long"
  }

  # Reserve biggest pool of IPs
  default = 16
}

variable "subnet_netmask" {
  description = "Netmask length for the main VPC subnets"
  type        = number
  validation {
    condition     = var.subnet_netmask > var.vpc_netmask && var.subnet_netmask < 32
    error_message = "VPC subnet netmask too short or too long"
  }

  # Allow for 32 subnets and 2k hosts in each subnet
  default = 21
}

variable "ec2_connect_endpoints" {
  description = "Number of EC2 Instance Connect Endpoints for current region"
  type        = number
  validation {
    condition     = var.ec2_connect_endpoints >= 0 && var.ec2_connect_endpoints <= length(data.aws_availability_zones.available.names)
    error_message = "Maximum number of endpoints cannot exceed number of AZs"
  }

  # Set up only one due to low quota on free account
  default = 1
}

variable "allow_frontend_services" {
  description = "IP addresses allowed to access fronted services"
  type        = map(string)

  validation {
    condition     = alltrue([for k, v in var.allow_frontend_services : can(cidrnetmask(v))])
    error_message = "Must be a valid CIDR"
  }

  # No access by default
  default = {}
}
