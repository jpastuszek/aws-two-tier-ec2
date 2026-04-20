# Find latest Amazon provided AMI for Debian
data "aws_ami" "debian" {
  owners      = ["amazon"]
  name_regex  = "^debian-13-amd64-"
  most_recent = true
}

# TODO: profile, SG, keys?, mdsv2

# Provision frontend instance to external subnet
# resource "aws_instance" "frontend" {
#   # Use latest Debina AMI
#   ami           = data.aws_ami.debian.id
#   instance_type = "t3.micro"

#   subnet_id = aws_subnet.external["eu-west-1a"].id
#   security_groups = [
#     aws_security_group.outband.id,
#     aws_security_group.admin_service_ssh.id,
#     aws_security_group.service_https.id,
#   ]

#   metadata_options {
#     http_tokens = "required" # Enforce IMDSv2
#   }

#   tags = {
#     Name = "external"
#   }

#   # Don't recreate when new AMI is released
#   lifecycle {
#     ignore_changes = [ami]
#   }
# }
