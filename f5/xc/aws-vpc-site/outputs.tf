output "name" {
  description = "Name of the configured AWS VPC Site."
  value       = f5xc_aws_vpc_site.this.name
}

output "id" {
  description = "ID of the configured AWS VPC Site."
  value       = f5xc_aws_vpc_site.this.uid
}

#-----------------------------------------------------
# SSH Key
#-----------------------------------------------------

output "ssh_private_key_pem" {
  description = "AWS VPC Site generated private key."
  value       = (null == local.ssh_key) ? tls_private_key.key.private_key_pem : null
  sensitive   = true
}

output "ssh_private_key_openssh" {
  description = "AWS VPC Site generated OpenSSH private key."
  value       = (null == local.ssh_key) ? tls_private_key.key.private_key_openssh : null
  sensitive   = true
}

output "ssh_public_key" {
  description = "AWS VPC Site public key."
  value       = coalesce(local.ssh_key, tls_private_key.key.public_key_openssh)
}

#-----------------------------------------------------
# AWS Site apply action output parameters
#-----------------------------------------------------

output "apply_tf_output_map" {
  description = "AWS Site apply terraform output parameter."
  value       = try(local.output_map, null)
}

#-----------------------------------------------------
# AWS VPC Network output parameters
#-----------------------------------------------------

output "vpc_id" {
  description = "The ID of the VPC."
  value       = local.create_aws_vpc ? module.aws_vpc_network[0].vpc_id : coalesce(local.vpc_id, "")
}

output "vpc_cidr" {
  description = "The CIDR block of the VPC."
  value       = local.create_aws_vpc ? module.aws_vpc_network[0].vpc_cidr : coalesce(local.vpc_cidr, "")
}

output "outside_subnet_ids" {
  description = "The IDs of the outside subnets."
  value       = local.outside_subnet_ids
}

output "outside_route_table_ids" {
  description = "The IDs of the outside route tables."
  value       = data.aws_route_table.outside_route_tables[*].id
}

output "inside_subnet_ids" {
  description = "The IDs of the inside subnets."
  value       = local.inside_subnet_ids
}

output "inside_route_table_ids" {
  description = "The IDs of the inside route tables."
  value       = data.aws_route_table.inside_route_tables[*].id
}

output "workload_subnet_ids" {
  description = "The IDs of the workload subnets."
  value       = local.workload_subnet_ids
}

output "workload_route_table_ids" {
  description = "The IDs of the workload route tables."
  value       = data.aws_route_table.workload_route_tables[*].id
}

output "local_subnet_ids" {
  description = "The IDs of the local subnets."
  value       = local.local_subnet_ids
}

output "local_route_table_ids" {
  description = "The IDs of the local route tables."
  value       = data.aws_route_table.local_route_tables[*].id
}

output "internet_gateway_id" {
  description = "The ID of the internet gateway."
  value       = local.create_aws_vpc ? module.aws_vpc_network[0].internet_gateway_id : ""
}

output "outside_security_group_id" {
  description = "The ID of the outside security group."
  value       = try(local.custom_security_group.outside_security_group_id, null) != null ? local.custom_security_group.outside_security_group_id : (local.create_aws_vpc ? module.aws_vpc_network[0].outside_security_group_id : null)
}

output "inside_security_group_id" {
  description = "The ID of the inside security group."
  value       = try(local.custom_security_group.inside_security_group_id, null) != null ? local.custom_security_group.inside_security_group_id : (local.create_aws_vpc ? module.aws_vpc_network[0].inside_security_group_id : null)
}
