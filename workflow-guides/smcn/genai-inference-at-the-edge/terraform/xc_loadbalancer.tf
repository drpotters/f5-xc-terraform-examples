# Create XC LB config
resource "f5xc_origin_pool" "op" {
  depends_on  = [f5xc_tf_params_action.apply_aws_vpc]
  name        = format("%s-origin-pool", var.project_prefix)
  namespace   = var.xc_namespace
  description = format("Origin pool pointing to origin server for %s", var.project_prefix)

  origin_servers = [
    {
      choice = {
        k8s_service = {
          service_info_choice = {
            service_name = var.serviceName
          }
          network_choice = {
            inside_network = true
          }
          site_locator = {
            choice = {
              site = {
                name      = f5xc_aws_vpc_site.this.name
                namespace = "system"
              }
            }
          }
        }
      }
    }
  ]

  tls_choice = {
    no_tls = true
  }

  port_choice = {
    port = tonumber(var.serviceport)
  }

  upstream_conn_pool_reuse_type = {
    map_downstream_to_upstream_conn_pool_type_choice = {
      enable_conn_pool_reuse = true
    }
  }

  endpoint_selection     = ["LOCAL_PREFERRED"]
  loadbalancer_algorithm = ["LB_OVERRIDE"]
}

resource "f5xc_app_firewall" "waap-tf" {
  name        = format("%s-firewall", var.project_prefix)
  description = format("WAF in block mode for %s", var.project_prefix)
  namespace   = var.xc_namespace

  allowed_response_codes_choice = {
    allow_all_response_codes = true
  }

  anonymization_setting_choice = {
    default_anonymization = true
  }

  blocking_page_choice = {
    use_default_blocking_page = true
  }

  detection_setting_choice = {
    default_detection_settings = true
  }

  enforcement_mode_choice = jsondecode(
    tobool(var.xc_waf_blocking) ? jsonencode({ blocking = true }) : jsonencode({ monitoring = true })
  )
}

resource "f5xc_http_loadbalancer" "lb_https" {
  depends_on  = [f5xc_origin_pool.op]
  name        = format("%s-load-balancer", var.project_prefix)
  namespace   = var.xc_namespace
  description = format("HTTP load balancer object for %s origin server", var.project_prefix)
  domains     = [var.app_domain]

  advertise_choice = {
    advertise_on_public_default_vip = true
  }

  loadbalancer_type_choice = {
    https_auto_cert = {
      add_hsts      = false
      http_redirect = true
      mtls_choice = {
        no_mtls = true
      }
      path_normalize_choice = {
        enable_path_normalize = true
      }
      tls_config = {
        choice = {
          default_security = true
        }
      }
    }
  }

  default_route_pools = [
    {
      pool_choice = {
        pool = {
          name      = f5xc_origin_pool.op.name
          namespace = var.xc_namespace
        }
      }
      weight = 1
    }
  ]

  api_discovery_choice = {
    disable_api_discovery = true
  }

  api_testing_choice = {
    disable_api_testing = true
  }

  waf_choice = {
    app_firewall = {
      name      = f5xc_app_firewall.waap-tf.name
      namespace = var.xc_namespace
    }
  }

  hash_policy_choice = {
    source_ip_stickiness = true
  }

  service_policy_choice = {
    service_policies_from_namespace = true
  }

  user_id_choice = {
    user_id_client_ip = true
  }

  more_option = {
    idle_timeout = 600000
  }
}
