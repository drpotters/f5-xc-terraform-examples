resource "f5xc_origin_pool" "bookinfo_details" {
  name        = format("%s-bookinfo-details", local.name)
  namespace   = local.xc_namespace
  description = "Origin Pool pointing to bookinfo details service"

  origin_servers = [
    {
      choice = {
        private_ip = {
          private_ip_choice = {
            ip = local.aks_node_private_ip
          }
          site_locator = {
            choice = {
              site = {
                namespace = "system"
                name      = local.azure_site_name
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
    port = local.details_node_port
  }

  upstream_conn_pool_reuse_type = {
    map_downstream_to_upstream_conn_pool_type_choice = {
      enable_conn_pool_reuse = true
    }
  }

  endpoint_selection     = ["LOCAL_PREFERRED"]
  loadbalancer_algorithm = ["LB_OVERRIDE"]
}

resource "f5xc_http_loadbalancer" "bookinfo_details" {
  name        = format("%s-bookinfo-details", local.name)
  namespace   = local.xc_namespace
  description = "HTTP Load Balancer object for bookinfo details service"

  domains = [local.details_domain]

  advertise_choice = {
    advertise_custom = {
      advertise_where = [
        {
          choice = {
            site = {
              network = ["SITE_NETWORK_INSIDE"]
              site = {
                namespace = "system"
                name      = local.aws_site_name
              }
            }
          }
        }
      ]
    }
  }

  default_route_pools = [
    {
      pool_choice = {
        pool = {
          name      = f5xc_origin_pool.bookinfo_details.name
          namespace = local.xc_namespace
        }
      }
      weight = 1
    }
  ]

  loadbalancer_type_choice = {
    http = {
      port_choice = {
        port = 80
      }
    }
  }

  api_discovery_choice = {
    disable_api_discovery = true
  }

  api_testing_choice = {
    disable_api_testing = true
  }

  waf_choice = {
    disable_waf = true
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
}
