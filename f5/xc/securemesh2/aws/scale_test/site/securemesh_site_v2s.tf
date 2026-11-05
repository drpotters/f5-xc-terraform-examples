resource "f5xc_securemesh_site_v2" "site" {
  name      = var.f5xc_cluster_name
  namespace = "system"

  tunnel_type = ["SITE_TO_SITE_TUNNEL_IPSEC_OR_SSL"]

  logs_receiver_choice = {
    logs_streaming_disabled = true
  }

  blocked_services_choice = {
    block_all_services = true
  }

  network_policy_choice = {
    no_network_policy = true
  }

  forward_proxy_choice = {
    no_forward_proxy = true
  }

  ha_choice = var.master_node_count == 1 ? {
    disable_ha = true
  } : {
    enable_ha = true
  }

  provider_choice = var.secure_mesh_site_provider == "aws" ? {
    aws = {
      orchestration_choice = {
        not_managed = {}
      }
    }
  } : var.secure_mesh_site_provider == "azure" ? {
    azure = {
      orchestration_choice = {
        not_managed = {}
      }
    }
  } : var.secure_mesh_site_provider == "gcp" ? {
    gcp = {
      orchestration_choice = {
        not_managed = {}
      }
    }
  } : {
    oci = {
      orchestration_choice = {
        not_managed = {}
      }
    }
  }

  software_settings {
    sw {
      default_sw_version = true
    }
    os {
      default_os_version = true
    }
  }

  offline_survivability_mode {
    offline_survivability_mode_choice = {
      no_offline_survivability_mode = true
    }
  }

  performance_enhancement_mode {
    perf_mode_l7_enhanced = true
  }

  upgrade_settings {
    kubernetes_upgrade_drain {
      kubernetes_upgrade_drain_enable_choice = {
        disable_upgrade_drain = true
      }
    }
  }

  local_vrf {
    default_config = true
    default_sli_config = true
  }

  no_s2s_connectivity_sli = true
  no_s2s_connectivity_slo = true

  re_select {
    geo_proximity = true
  }

  load_balancing {
    vip_vrrp_mode = "VIP_VRRP_DISABLE"
  }
}

output "site" {
  value = {
    raw   = f5xc_securemesh_site_v2.site
    token = f5xc_token.token.content
  }
}
