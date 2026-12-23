output "tenant_name" {
  value       = try(regex("^https://([^.]+)\\.", coalesce(var.xc_api_url, ""))[0], null)
  description = "XC Tenant Name"
}

output "default_namespace_uid" {
  value       = data.f5xc_namespace.this.uid
  description = "UID of the default XC namespace (verifies API credentials)"
}
