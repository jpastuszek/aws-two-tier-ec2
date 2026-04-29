/**
 * # AWS Two Tier EC2 Terraform/OpenTofu example
 *
 * This example illustrates basic setup of two tier VPC network with EC2 instances serving a webpage.
 *
 * This configuration will provision two EC2 instances in two VPC subnets:
 *
 *  * `frontend` instance in `external` subnet:
 *    - Public EIP will be allocated for access from the internet.
 *    - It will serve an example page on HTTP.
 *    - Access to the webpage is restricted to IPs listed in `allow_frontend_services` CIDR list.
 *    - The instance can access `backend` instance on port 80.
 *  * `backend` instance in `internal` subnet:
 *    - Only gets private IP.
 *    - It will be able to reach internet via NAT gateway.
 *    - It will serve an example page on HTTP.
 *
 * This configuration can be provisioned with Terraform or OpenTofu using `apply` command.
 * AWS access key and default region needs to be configured in the environment.
 *
 * To allow access to public web service, set `allow_frontend_services` input variable to map of description and CIDR of allowed IP or network.
 *
 * See `inputs.tf` for other configuration variables.
 *
 * ## Example usage:
 *
 * ```sh
 * tofu apply -var 'allow_frontend_services={"Office IP": "<your public IP>/32"}'
 * ```
 */
