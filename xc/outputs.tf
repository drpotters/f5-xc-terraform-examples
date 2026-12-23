output "xc_lb_name" {
  value = nonsensitive(f5xc_http_loadbalancer.lb_https.name)
}

output "xc_waf_name" {
  value = nonsensitive(f5xc_app_firewall.waap-tf.name)
}

output "endpoint" {
  value = var.app_domain
}

output "az_ce_site_pub_ip" {
  value = tobool(var.az_ce_site) ? regex("master_public_ip_address = \"((?:\\d{1,3}\\.){3}\\d{1,3})\"", f5xc_tf_params_action.action_apply[0].tf_output) : null
}

output "lb_cname" {
  value = f5xc_http_loadbalancer.lb_https.host_name
}
