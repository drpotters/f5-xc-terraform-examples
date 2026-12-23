output "name" {
  value       = f5xc_enhanced_firewall_policy.aws_fw_rules.name
  description = "Enhanced Firewall Policy Name"
}

output "namespace" {
  value       = f5xc_enhanced_firewall_policy.aws_fw_rules.namespace
  description = "Enhanced Firewall Policy Namespace"
}
