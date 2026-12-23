resource "random_integer" "ssh_port" {
  min = 9000
  max = 9999
}

resource "f5xc_tcp_loadbalancer" "azure_ssh_access" {
  name      = format("azure-%s-ssh", local.workload_name)
  namespace = "default"

  port_choice = {
    listen_port = random_integer.ssh_port.result
  }

  advertise_choice = {
    advertise_on_public_default_vip = true
  }

  cluster_retract_choice = {
    retract_cluster = true
  }

  hash_policy_choice = {
    hash_policy_choice_round_robin = true
  }

  loadbalancer_type_choice = {
    tcp = true
  }

  service_policy_choice = {
    no_service_policies = true
  }

  sni_default_lb_choice = {
    no_sni = true
  }

  origin_pools_weights = [
    {
      weight   = 1
      priority = 1
      pool_choice = {
        pool = {
          name      = f5xc_origin_pool.azure_ssh_access.name
          namespace = f5xc_origin_pool.azure_ssh_access.namespace
        }
      }
    }
  ]
}

resource "f5xc_origin_pool" "azure_ssh_access" {
  name                   = format("azure-%s-ssh", local.workload_name)
  namespace              = "default"
  endpoint_selection     = ["LOCAL_PREFERRED"]
  loadbalancer_algorithm = ["LB_OVERRIDE"]

  port_choice = {
    port = 22
  }

  tls_choice = {
    no_tls = true
  }

  upstream_conn_pool_reuse_type = {
    map_downstream_to_upstream_conn_pool_type_choice = {
      enable_conn_pool_reuse = true
    }
  }

  origin_servers = [
    {
      choice = {
        private_ip = {
          network_choice = {
            inside_network = true
          }
          private_ip_choice = {
            ip = var.azure_vm_private_ip
          }
          site_locator = {
            choice = {
              site = {
                name      = var.azure_site_name
                namespace = "system"
              }
            }
          }
        }
      }
    }
  ]
}
