# AWS Two Tier EC2 Terraform/OpenTofu example

This example illustrates basic setup of two tier VPC network with EC2 instances serving a webpage.

This configuration will provision two EC2 instances in two VPC subnets:

 * `frontend` instance in `external` subnet:
   - Public EIP will be allocated for access from the internet.
   - It will serve an example page on HTTP.
   - Access to the webpage is restricted to IPs listed in `allow_frontend_services` CIDR list.
   - The instance can access `backend` instance on port 80.
 * `backend` instance in `internal` subnet:
   - Only gets private IP.
   - It will be able to reach internet via NAT gateway.
   - It will serve an example page on HTTP.

This configuration can be provisioned with Terraform or OpenTofu using `apply` command.
AWS access key and default region needs to be configured in the environment.

To allow access to public web service, set `allow_frontend_services` input variable to map of description and CIDR of allowed IP or network.

See `inputs.tf` for other configuration variables.

## Example usage:

```sh
tofu apply -var 'allow_frontend_services={"Office IP": "<your public IP>/32"}'
```

## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.42.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [aws_ec2_instance_connect_endpoint.external](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_instance_connect_endpoint) | resource |
| [aws_ec2_managed_prefix_list.allow_frontend_service](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_managed_prefix_list) | resource |
| [aws_ec2_managed_prefix_list_entry.allow_frontend_service](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_managed_prefix_list_entry) | resource |
| [aws_eip.frontend](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eip) | resource |
| [aws_iam_instance_profile.backend](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_instance_profile) | resource |
| [aws_iam_instance_profile.frontend](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_instance_profile) | resource |
| [aws_iam_role.backend](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role.frontend](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_instance.backend](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/instance) | resource |
| [aws_instance.frontend](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/instance) | resource |
| [aws_internet_gateway.main](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/internet_gateway) | resource |
| [aws_nat_gateway.main](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/nat_gateway) | resource |
| [aws_route_table.external](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table) | resource |
| [aws_route_table.internal](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table) | resource |
| [aws_route_table_association.external](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association) | resource |
| [aws_route_table_association.internal](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association) | resource |
| [aws_security_group.admin_access](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_security_group.admin_service_ssh](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_security_group.backend_access](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_security_group.backend_service](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_security_group.frontend_service](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_security_group.outband](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_subnet.external](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet) | resource |
| [aws_subnet.internal](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet) | resource |
| [aws_vpc.main](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc) | resource |
| [aws_vpc_ipam.main](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_ipam) | resource |
| [aws_vpc_ipam_pool.main](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_ipam_pool) | resource |
| [aws_vpc_ipam_pool.vpc](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_ipam_pool) | resource |
| [aws_vpc_ipam_pool_cidr.main](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_ipam_pool_cidr) | resource |
| [aws_vpc_ipam_pool_cidr.vpc](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_ipam_pool_cidr) | resource |
| [aws_vpc_security_group_egress_rule.admin_access-ssh](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_egress_rule) | resource |
| [aws_vpc_security_group_egress_rule.outband](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_egress_rule) | resource |
| [aws_vpc_security_group_ingress_rule.admin_service_ssh](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule) | resource |
| [aws_vpc_security_group_ingress_rule.backend_service-http](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule) | resource |
| [aws_vpc_security_group_ingress_rule.frontend_service-http](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule) | resource |
| [aws_ami.ubuntu](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/ami) | data source |
| [aws_availability_zones.available](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/availability_zones) | data source |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_iam_policy_document.ec2_assume_role](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_allow_frontend_services"></a> [allow\_frontend\_services](#input\_allow\_frontend\_services) | IP addresses allowed to access fronted services | `map(string)` | `{}` | no |
| <a name="input_ec2_connect_endpoints"></a> [ec2\_connect\_endpoints](#input\_ec2\_connect\_endpoints) | Number of EC2 Instance Connect Endpoints for current region | `number` | `1` | no |
| <a name="input_region_pool_netmask"></a> [region\_pool\_netmask](#input\_region\_pool\_netmask) | Netmask length for region IP pool | `number` | `12` | no |
| <a name="input_region_pool_network"></a> [region\_pool\_network](#input\_region\_pool\_network) | Network address for current region | `string` | `"10.0.0.0"` | no |
| <a name="input_subnet_netmask"></a> [subnet\_netmask](#input\_subnet\_netmask) | Netmask length for the main VPC subnets | `number` | `21` | no |
| <a name="input_vpc_netmask"></a> [vpc\_netmask](#input\_vpc\_netmask) | Netmask length for main VPC network | `number` | `16` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_backend_instance_id"></a> [backend\_instance\_id](#output\_backend\_instance\_id) | Instance ID for the backend server |
| <a name="output_backend_private_ip"></a> [backend\_private\_ip](#output\_backend\_private\_ip) | Private IP of the backend server |
| <a name="output_frontend_instance_id"></a> [frontend\_instance\_id](#output\_frontend\_instance\_id) | Instance ID for the frontend server |
| <a name="output_frontend_private_ip"></a> [frontend\_private\_ip](#output\_frontend\_private\_ip) | Private IP of the frontend server |
| <a name="output_frontend_public_ip"></a> [frontend\_public\_ip](#output\_frontend\_public\_ip) | Public IP of the frontend server |
| <a name="output_frontend_public_url"></a> [frontend\_public\_url](#output\_frontend\_public\_url) | URL for the frontend server web service |
