/**
 * # AWS Two Tier EC2 Terraform/OpenTofu example
 *
 * This example illustrates basic setup of two tier VPC network.
 *
 * There will be two EC2 instances provisioned in two tiers:
 *
 *  * `frontend` instance in `external` subnet:
 *    - Public EIP will be allocated.
 *    - It will serve an example page on HTTP.
 *  * `backend` instance in `internal` subnet:
 *    - Only gets private IP.
 *    - It will be able to reach internet via NAT gateway.
 *    - It will serve an example page on HTTP.
 *
 * This configuration can be provisioned with `terraform` or `tofu` `apply` command given AWS access key and default region are configured.
 */
