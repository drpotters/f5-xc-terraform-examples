resource "f5xc_token" "token" {
  name      = var.f5xc_cluster_name
  namespace = "system"
  type      = "JWT"
  site_name = var.f5xc_cluster_name

  depends_on = [f5xc_securemesh_site_v2.site]

  lifecycle {
    replace_triggered_by = [f5xc_securemesh_site_v2.site.uid]
  }
}

output "token" {
  value = f5xc_token.token.content
}