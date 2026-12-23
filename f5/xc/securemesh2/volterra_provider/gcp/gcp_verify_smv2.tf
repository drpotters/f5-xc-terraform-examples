resource "f5xc_securemesh_site_v2" "smv2-gcp-tf-one" {
  name        = "smv2-gcp-tf-one"
  namespace   = "system"
  tunnel_type = ["SITE_TO_SITE_TUNNEL_IPSEC_OR_SSL"]

  blocked_services_choice = {
    block_all_services = true
  }

  enterprise_proxy_choice = {
    f5_proxy = true
  }

  node_ha_choice = {
    enable_ha = true
  }

  logs_receiver_choice = {
    logs_streaming_disabled = true
  }

  load_balancing = {
    vip_vrrp_mode = ["VIP_VRRP_DISABLE"]
  }

  provider_choice = {
    gcp = {
      orchestration_choice = {
        not_managed = {
          node_list = [
            {
              hostname = "gcp-tf-ctrl-0"
              type     = "Control"
              interface_list = [
                {
                  name = "ens4"
                  address_choice = {
                    dhcp_client = true
                  }
                  interface_choice = {
                    ethernet_interface = {
                      device = "ens4"
                      mac    = "7c:1e:52:48:de:02"
                    }
                  }
                  network_option = {
                    network_choice = {
                      site_local_network = true
                    }
                  }
                },
                {
                  name = "ens5"
                  address_choice = {
                    dhcp_client = true
                  }
                  interface_choice = {
                    ethernet_interface = {
                      device = "ens5"
                      mac    = "60:45:bd:48:de:08"
                    }
                  }
                  network_option = {
                    network_choice = {
                      site_local_inside_network = true
                    }
                  }
                },
              ]
            },
            {
              hostname = "gcp-tf-ctrl-1"
              type     = "Control"
              interface_list = [
                {
                  name = "ens4"
                  address_choice = {
                    dhcp_client = true
                  }
                  interface_choice = {
                    ethernet_interface = {
                      device = "ens4"
                      mac    = "7c:1e:52:48:de:12"
                    }
                  }
                  network_option = {
                    network_choice = {
                      site_local_network = true
                    }
                  }
                },
                {
                  name = "ens5"
                  address_choice = {
                    dhcp_client = true
                  }
                  interface_choice = {
                    ethernet_interface = {
                      device = "ens5"
                      mac    = "60:45:bd:48:de:18"
                    }
                  }
                  network_option = {
                    network_choice = {
                      site_local_inside_network = true
                    }
                  }
                },
              ]
            },
            {
              hostname = "gcp-tf-ctrl-2"
              type     = "Control"
              interface_list = [
                {
                  name = "ens4"
                  address_choice = {
                    dhcp_client = true
                  }
                  interface_choice = {
                    ethernet_interface = {
                      device = "ens4"
                      mac    = "7c:1e:52:48:de:22"
                    }
                  }
                  network_option = {
                    network_choice = {
                      site_local_network = true
                    }
                  }
                },
                {
                  name = "ens5"
                  address_choice = {
                    dhcp_client = true
                  }
                  interface_choice = {
                    ethernet_interface = {
                      device = "ens5"
                      mac    = "60:45:bd:48:de:28"
                    }
                  }
                  network_option = {
                    network_choice = {
                      site_local_inside_network = true
                    }
                  }
                },
              ]
            },
            {
              hostname = "gcp-tf-wrkr-1"
              type     = "Worker"
              interface_list = [
                {
                  name = "ens4"
                  address_choice = {
                    dhcp_client = true
                  }
                  interface_choice = {
                    ethernet_interface = {
                      device = "ens4"
                      mac    = "7c:1e:52:48:de:32"
                    }
                  }
                  network_option = {
                    network_choice = {
                      site_local_network = true
                    }
                  }
                },
                {
                  name = "ens5"
                  address_choice = {
                    dhcp_client = true
                  }
                  interface_choice = {
                    ethernet_interface = {
                      device = "ens5"
                      mac    = "60:45:bd:48:de:38"
                    }
                  }
                  network_option = {
                    network_choice = {
                      site_local_inside_network = true
                    }
                  }
                },
              ]
            },
          ]
        }
      }
    }
  }

  software_settings = {
    os = {
      operating_system_version_choice = {
        operating_system_version = "9.2025.39"
      }
    }
    sw = {
      volterra_sw_version_choice = {
        volterra_software_version = "crt-20250701-0190"
      }
    }
  }
}
