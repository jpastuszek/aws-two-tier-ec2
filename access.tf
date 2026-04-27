## Access to service hosted

# IP list used to allow access to frontend services
resource "aws_ec2_managed_prefix_list" "allow_frontend_service" {
  name           = "Access to frontend server service"
  address_family = "IPv4"
  max_entries    = max(1, length(var.allow_frontend_services))

  tags = {
    Name = "Frontend Service Access"
  }
}

resource "aws_ec2_managed_prefix_list_entry" "allow_frontend_service" {
  for_each = var.allow_frontend_services

  description    = each.key
  cidr           = each.value
  prefix_list_id = aws_ec2_managed_prefix_list.allow_frontend_service.id
}

# Frontend service
resource "aws_security_group" "frontend_service" {
  name        = "frontend_service"
  description = "Allow inbound traffic from allow-list"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "frontend_service"
  }
}

# Note that in real usecase use TLS
resource "aws_vpc_security_group_ingress_rule" "frontend_service-http" {
  security_group_id = aws_security_group.frontend_service.id
  prefix_list_id    = aws_ec2_managed_prefix_list.allow_frontend_service.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

# Backend service
resource "aws_security_group" "backend_access" {
  name        = "backend_access"
  description = "Allow access to backend serice"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "backend_access"
  }
}

resource "aws_security_group" "backend_service" {
  name        = "backend_service"
  description = "Allow inbound traffic to service"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "backend_service"
  }
}

# Note that in real usecase use TLS for internal traffic as well
resource "aws_vpc_security_group_ingress_rule" "backend_service-http" {
  security_group_id            = aws_security_group.backend_service.id
  referenced_security_group_id = aws_security_group.backend_access.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}
