## AMIs used

# Find latest Amazon provided AMI for Ubuntu 24.04
data "aws_ami" "ubuntu" {
  owners      = ["amazon"]
  name_regex  = "ubuntu-noble-24.04-amd64-server-"
  most_recent = true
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
    aws_security_group.frontend_service.id,
    # Allow access to backend service
    aws_security_group.backend_access.id,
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

# Show instance information
output "frontend_instance_id" {
  value = aws_instance.frontend.id
}

output "frontend_private_ip" {
  value = aws_instance.frontend.private_ip
}

# Allocate static public IP address for frontend server
resource "aws_eip" "frontend" {
  domain   = "vpc"
  instance = aws_instance.frontend.id

  tags = {
    Name = "fronted"
  }
}

data "http" "frontend" {
  url = "http://${aws_eip.frontend.public_ip}"
  retry {
    attempts     = 10
    min_delay_ms = 200
  }
}

# Validate that provisioned service is working
check "frontend" {
  assert {
    condition     = data.http.frontend.status_code == 200
    error_message = "Fronted URL ${data.http.frontend.url} returned an unhealthy status code"
  }
  assert {
    condition     = can(regex("Caddy Web Server", data.http.frontend.response_body))
    error_message = "Fronted URL ${data.http.frontend.url} returned an unhealthy status code"
  }
}

# Provide some output data on provisioned service
output "frontend_public_ip" {
  value = aws_eip.frontend.public_ip
}

output "frontend_public_url" {
  value = "http://${aws_eip.frontend.public_dns}"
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
    aws_security_group.backend_service.id,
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

# Show instance information
output "backend_instance_id" {
  value = aws_instance.backend.id
}

output "backend_private_ip" {
  value = aws_instance.backend.private_ip
}
