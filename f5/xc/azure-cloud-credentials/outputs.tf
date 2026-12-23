output "name" {
  value       = ("" == var.azure_cloud_credentials_name) ? f5xc_cloud_credentials.this[0].name : var.azure_cloud_credentials_name
  description = "Created XC Cloud Credentials name"
}

output "namespace" {
  value       = ("" == var.azure_cloud_credentials_name) ? f5xc_cloud_credentials.this[0].namespace : "system"
  description = "The namespace in which the XC Cloud Credentials is created"
}

output "id" {
  value       = ("" == var.azure_cloud_credentials_name) ? f5xc_cloud_credentials.this[0].uid : null
  description = "ID of the created XC Cloud Credentials"
}
