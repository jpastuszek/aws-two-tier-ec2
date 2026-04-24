## AMIs used

# Find latest Amazon provided AMI for Ubuntu 24.04
data "aws_ami" "ubuntu" {
  owners      = ["amazon"]
  name_regex  = "ubuntu-noble-24.04-amd64-server-"
  most_recent = true
}

## Access to services hosted

# HTTP services
resource "aws_security_group" "service_http" {
  name        = "service_http"
  description = "Allow HTTP inbound traffic"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "service_http"
  }
}

resource "aws_vpc_security_group_ingress_rule" "service_http" {
  security_group_id = aws_security_group.service_http.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

# HTTPS services
resource "aws_security_group" "service_https" {
  name        = "service_https"
  description = "Allow HTTPS inbound traffic"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "service_https"
  }
}

resource "aws_vpc_security_group_ingress_rule" "service_https" {
  security_group_id = aws_security_group.service_https.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

## Policies

# Allow EC2 instance to assume given role
data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

## Frontend server

# Role for frontend instances
resource "aws_iam_role" "frontend" {
  name               = "frontend"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

resource "aws_iam_instance_profile" "frontend" {
  name = "frontend"
  role = aws_iam_role.frontend.name
}

# Provision frontend instance to external subnet
resource "aws_instance" "frontend" {
  # Use latest Debina AMI
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"

  subnet_id = element([for k, v in aws_subnet.external : v.id], 1)
  vpc_security_group_ids = [
    aws_security_group.outband.id,
    aws_security_group.admin_service_ssh.id,
    aws_security_group.service_http.id,
    aws_security_group.service_https.id,
  ]

  iam_instance_profile = aws_iam_instance_profile.frontend.name

  # Configure a web server
  user_data_replace_on_change = true
  user_data                   = file("user_data-frontend.sh")

  metadata_options {
    http_tokens = "required" # Enforce IMDSv2
  }

  tags = {
    Name = "fronted"
  }

  # Don't recreate when new AMI is released
  lifecycle {
    ignore_changes = [ami]
  }
}

# # Allocate static public IP address for frontend server
resource "aws_eip" "frontend" {
  domain   = "vpc"
  instance = aws_instance.frontend.id

  tags = {
    Name = "fronted"
  }

  depends_on = [aws_internet_gateway.main]
}

## Backend server

# Role for backend instances
resource "aws_iam_role" "backend" {
  name               = "backend"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

resource "aws_iam_instance_profile" "backend" {
  name = "backend"
  role = aws_iam_role.backend.name
}

# Provision backend instance to internal subnet
resource "aws_instance" "backend" {
  # Use latest Debina AMI
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"

  subnet_id = element([for k, v in aws_subnet.internal : v.id], 2)
  vpc_security_group_ids = [
    aws_security_group.outband.id,
    aws_security_group.admin_service_ssh.id,
    # Note that in real usecase one would use TLS for internal traffic as well
    aws_security_group.service_http.id,
  ]

  iam_instance_profile = aws_iam_instance_profile.backend.name

  # Configure a web server
  user_data_replace_on_change = true
  user_data                   = file("user_data-backend.sh")

  metadata_options {
    http_tokens = "required" # Enforce IMDSv2
  }

  tags = {
    Name = "backend"
  }

  # Don't recreate when new AMI is released
  lifecycle {
    ignore_changes = [ami]
  }
}
