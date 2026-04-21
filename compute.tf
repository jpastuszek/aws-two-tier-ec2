# Access to services hosted

# HTTPS services
resource "aws_security_group" "service_https" {
  name        = "service_https"
  description = "Allow HTTPS inbound traffic"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "service_https"
  }
}

resource "aws_vpc_security_group_ingress_rule" "service_https-ipv4" {
  security_group_id = aws_security_group.service_https.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_vpc_security_group_ingress_rule" "service_https-ipv6" {
  security_group_id = aws_security_group.service_https.id
  cidr_ipv6         = "::/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

# Roles and profiles

# Allow EC2 instance to assum this role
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

# Role for frontend instances
resource "aws_iam_role" "frontend" {
  name               = "frontend"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

resource "aws_iam_instance_profile" "frontend" {
  name = "frontend"
  role = aws_iam_role.frontend.name
}

# Find latest Amazon provided AMI for Ubuntu 24.04
data "aws_ami" "debian" {
  owners      = ["amazon"]
  name_regex  = "ubuntu-noble-24.04-amd64-server-"
  most_recent = true
}

# TODO: profile, SG, keys?, mdsv2

# Provision frontend instance to external subnet
resource "aws_instance" "frontend" {
  # Use latest Debina AMI
  ami           = data.aws_ami.debian.id
  instance_type = "t3.micro"

  subnet_id = aws_subnet.external["eu-west-1a"].id
  security_groups = [
    aws_security_group.outband.id,
    aws_security_group.admin_service_ssh.id,
    aws_security_group.service_https.id,
  ]

  iam_instance_profile = aws_iam_instance_profile.frontend.name

  metadata_options {
    http_tokens = "required" # Enforce IMDSv2
  }

  tags = {
    Name = "external"
  }

  # Don't recreate when new AMI is released
  lifecycle {
    ignore_changes = [ami]
  }
}
