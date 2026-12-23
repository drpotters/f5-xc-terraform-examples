#-----------------------------------------------------
# SSH Key
#-----------------------------------------------------

resource "tls_private_key" "key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

#-----------------------------------------------------
# Cloud Credentials
#-----------------------------------------------------

resource "f5xc_cloud_credentials" "gcp" {
  count     = ("" == var.xc_gcp_cloud_credentials) ? 1 : 0
  name      = format("%s-creds", local.name)
  namespace = local.system_namespace

  cloud_choice = {
    gcp_cred_file = {
      credential_file = {
        secret_info_choice = {
          clear_secret_info = {
            url = "string:///${base64encode(local.xc_gcp_credentials)}"
          }
        }
      }
    }
  }
}

#-----------------------------------------------------
# Create a GCP VPC site
#-----------------------------------------------------

resource "f5xc_gcp_vpc_site" "perimeter" {
  name          = format("%s-gcp", local.name)
  namespace     = "system"
  description   = format("GCP VPC Site (%s)", local.name)
  labels        = local.tags
  gcp_region    = local.gcpRegion
  instance_type = local.instance_type
  ssh_key       = coalesce(var.ssh_key, tls_private_key.key.public_key_openssh)

  coordinates = {
    latitude  = module.region_locations.lookup[local.gcpRegion].latitude
    longitude = module.region_locations.lookup[local.gcpRegion].longitude
  }

  deployment_choice = {
    cloud_credentials = {
      name      = local.xc_gcp_cloud_credentials
      namespace = local.system_namespace
    }
  }

  logs_receiver_choice = {
    logs_streaming_disabled = true
  }

  site_type_choice = {
    ingress_egress_gw = {
      gcp_certified_hw = "gcp-byol-multi-nic-voltmesh"
      node_number      = local.num_volterra_nodes
      gcp_zone_names   = local.zones

      forward_proxy_choice = {
        no_forward_proxy = true
      }

      global_network_choice = {
        global_network_list = {
          global_network_connections = [
            {
              connection_choice = {
                slo_to_global_dr = {
                  global_vn = {
                    name      = local.xc_global_vn_name
                    namespace = "system"
                  }
                }
              }
            }
          ]
        }
      }

      network_policy_choice = {
        no_network_policy = true
      }

      inside_static_route_choice = {
        no_inside_static_routes = true
      }

      outside_static_route_choice = {
        no_outside_static_routes = true
      }

      inside_network = {
        choice = {
          existing_network = {
            name = module.inside.network_name
          }
        }
      }

      inside_subnet = {
        choice = {
          existing_subnet = {
            subnet_name = module.inside.subnets_names[0]
          }
        }
      }

      outside_network = {
        choice = {
          existing_network = {
            name = module.outside.network_name
          }
        }
      }

      outside_subnet = {
        choice = {
          existing_subnet = {
            subnet_name = module.outside.subnets_names[0]
          }
        }
      }
    }
  }

  offline_survivability_mode = {
    offline_survivability_mode_choice = {
      enable_offline_survivability_mode = true
    }
  }

  # These shouldn't be necessary, but lifecycle is flaky without them
  depends_on = [module.inside, module.outside]
}

# Instruct F5 XC to provision the GCP VPC site
resource "f5xc_tf_params_action" "perimeter" {
  namespace       = f5xc_gcp_vpc_site.perimeter.namespace
  view_name       = f5xc_gcp_vpc_site.perimeter.name
  view_kind       = "gcp_vpc_site"
  action          = ["APPLY"]
  wait_for_action = true

  # These shouldn't be necessary, but lifecycle is flaky without them
  depends_on = [module.inside, module.outside, f5xc_gcp_vpc_site.perimeter]
}
