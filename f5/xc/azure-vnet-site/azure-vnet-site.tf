locals {
  site_name                      = ("" != var.prefix) ? format("%s-%s", var.prefix, var.name) : var.name
  azure_rg_name                  = ("" != var.prefix) ? format("%s-%s", var.prefix, var.azure_rg_name) : var.azure_rg_name
  site_description               = ("" != coalesce(var.site_description, "")) ? var.site_description : ""
  site_namespace                 = ("" != var.site_namespace) ? var.site_namespace : "system"
  tags                           = ("" != var.tags) ? jsondecode(var.tags) : {}
  offline_survivability_mode     = ("" != var.offline_survivability_mode) ? tobool(var.offline_survivability_mode) : false
  software_version               = ("" != coalesce(var.software_version, "")) ? var.software_version : null
  operating_system_version       = ("" != coalesce(var.operating_system_version, "")) ? var.operating_system_version : null
  site_type                      = ("" != coalesce(var.site_type, "")) ? var.site_type : "ingress_gw"
  nodes_disk_size                = ("" != var.nodes_disk_size) ? tonumber(var.nodes_disk_size) : 80
  ssh_key                        = ("" != coalesce(var.ssh_key, "")) ? var.ssh_key : null
  azure_rg_location              = var.azure_rg_location
  machine_type                   = ("" != coalesce(var.machine_type, "")) ? var.machine_type : "Standard_D3_v2"
  az_cloud_credentials_namespace = ("" != coalesce(var.az_cloud_credentials_namespace, "")) ? var.az_cloud_credentials_namespace : "system"
  jumbo                          = ("" != var.jumbo) ? tobool(var.jumbo) : null
  log_receiver                   = ("" != var.log_receiver) ? jsondecode(var.log_receiver) : null
  vnet_name_input                = ("" != coalesce(var.vnet_name, "")) ? var.vnet_name : null
  vnet_rg_name_input             = ("" != coalesce(var.vnet_rg_name, "")) ? var.vnet_rg_name : null
  vnet_rg_location_input         = ("" != coalesce(var.vnet_rg_location, "")) ? var.vnet_rg_location : null
  vnet_cidr                      = ("" != coalesce(var.vnet_cidr, "")) ? var.vnet_cidr : null
  apply_outside_sg_rules         = ("" != var.apply_outside_sg_rules) ? tobool(var.apply_outside_sg_rules) : true
  worker_nodes_per_az            = ("" != var.worker_nodes_per_az) ? tonumber(var.worker_nodes_per_az) : 0
  block_all_services             = ("" != var.block_all_services) ? tobool(var.block_all_services) : true
  blocked_service                = ("" != var.blocked_service) ? jsondecode(var.blocked_service) : null
  dc_cluster_group_inside_vn     = ("" != var.dc_cluster_group_inside_vn) ? jsondecode(var.dc_cluster_group_inside_vn) : null
  dc_cluster_group_outside_vn    = ("" != var.dc_cluster_group_outside_vn) ? jsondecode(var.dc_cluster_group_outside_vn) : null
  forward_proxy_allow_all        = ("" != var.forward_proxy_allow_all) ? tobool(var.forward_proxy_allow_all) : false
  sm_connection_public_ip        = ("" != var.sm_connection_public_ip) ? tobool(var.sm_connection_public_ip) : true

  master_nodes_in_az_count  = length(var.master_nodes_az_names)
  master_nodes_az_names     = var.master_nodes_az_names
  autogenerate_vnet         = !((length(var.existing_inside_subnets) > 0 && length(var.existing_outside_subnets) > 0) || (length(var.existing_local_subnets) > 0))
  vnet_resource_group       = coalesce(local.vnet_rg_name_input, local.azure_rg_name)
  vnet_name                 = coalesce(local.vnet_name_input, format("%s-vnet", local.site_name))
  default_outside_sg_name   = "security-group"
  location                  = coalesce(local.vnet_rg_location_input, local.azure_rg_location)
  existing_inside_rt_names  = var.existing_inside_rt_names
  generated_inside_rt_names = [for i in range(0, length(var.master_nodes_az_names)) : format("rt-%d", i)]

  inside_static_routes_mapped = [
    for r in var.inside_static_route_list : {
      config_mode_choice = jsondecode(
        r.custom_static_route != null ? jsonencode({
          custom_static_route = {
            attrs  = r.custom_static_route.attrs
            labels = r.custom_static_route.labels != null ? try(jsondecode(r.custom_static_route.labels), null) : null
            nexthop = r.custom_static_route.nexthop != null ? {
              type = r.custom_static_route.nexthop.type != null ? [r.custom_static_route.nexthop.type] : null
              interface = r.custom_static_route.nexthop.interface != null ? [{
                name      = r.custom_static_route.nexthop.interface.name
                namespace = coalesce(r.custom_static_route.nexthop.interface.namespace, "system")
              }] : null
              nexthop_address = r.custom_static_route.nexthop.nexthop_address != null ? {
                ver_choice = jsondecode(
                  r.custom_static_route.nexthop.nexthop_address.ipv4 != null && r.custom_static_route.nexthop.nexthop_address.ipv6 != null ? jsonencode({
                    dual_stack = {
                      ipv4 = { addr = r.custom_static_route.nexthop.nexthop_address.ipv4.addr }
                      ipv6 = { addr = r.custom_static_route.nexthop.nexthop_address.ipv6.addr }
                    }
                    }) : jsonencode({
                    ipv4 = r.custom_static_route.nexthop.nexthop_address.ipv4 != null ? {
                      addr = r.custom_static_route.nexthop.nexthop_address.ipv4.addr
                    } : null
                  })
                )
              } : null
            } : null
            subnets = [{
              ver_choice = {
                ipv4 = r.custom_static_route.subnets.ipv4 != null ? {
                  plen   = r.custom_static_route.subnets.ipv4.plen
                  prefix = r.custom_static_route.subnets.ipv4.prefix
                } : null
              }
            }]
          }
          }) : jsonencode({
          simple_static_route = r.simple_static_route
        })
      )
    }
  ]

  outside_static_routes_mapped = [
    for r in var.outside_static_route_list : {
      config_mode_choice = jsondecode(
        r.custom_static_route != null ? jsonencode({
          custom_static_route = {
            attrs  = r.custom_static_route.attrs
            labels = r.custom_static_route.labels != null ? try(jsondecode(r.custom_static_route.labels), null) : null
            nexthop = r.custom_static_route.nexthop != null ? {
              type = r.custom_static_route.nexthop.type != null ? [r.custom_static_route.nexthop.type] : null
              interface = r.custom_static_route.nexthop.interface != null ? [{
                name      = r.custom_static_route.nexthop.interface.name
                namespace = coalesce(r.custom_static_route.nexthop.interface.namespace, "system")
              }] : null
              nexthop_address = r.custom_static_route.nexthop.nexthop_address != null ? {
                ver_choice = jsondecode(
                  r.custom_static_route.nexthop.nexthop_address.ipv4 != null && r.custom_static_route.nexthop.nexthop_address.ipv6 != null ? jsonencode({
                    dual_stack = {
                      ipv4 = { addr = r.custom_static_route.nexthop.nexthop_address.ipv4.addr }
                      ipv6 = { addr = r.custom_static_route.nexthop.nexthop_address.ipv6.addr }
                    }
                    }) : jsonencode({
                    ipv4 = r.custom_static_route.nexthop.nexthop_address.ipv4 != null ? {
                      addr = r.custom_static_route.nexthop.nexthop_address.ipv4.addr
                    } : null
                  })
                )
              } : null
            } : null
            subnets = [{
              ver_choice = {
                ipv4 = r.custom_static_route.subnets.ipv4 != null ? {
                  plen   = r.custom_static_route.subnets.ipv4.plen
                  prefix = r.custom_static_route.subnets.ipv4.prefix
                } : null
              }
            }]
          }
          }) : jsonencode({
          simple_static_route = r.simple_static_route
        })
      )
    }
  ]

  perf_mode_choice = jsondecode(
    local.jumbo == null ? jsonencode({ perf_mode_l7_enhanced = true }) : jsonencode({ perf_mode_l3_enhanced = true })
  )
}

#-----------------------------------------------------
# SSH Key
#-----------------------------------------------------

resource "tls_private_key" "key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

#-----------------------------------------------------
# F5 XC Azure VNET Site
#-----------------------------------------------------

resource "f5xc_azure_vnet_site" "this" {
  name           = local.site_name
  description    = local.site_description
  namespace      = local.site_namespace
  labels         = local.tags
  resource_group = local.azure_rg_name
  machine_type   = local.machine_type
  disk_size      = local.nodes_disk_size
  tags           = local.tags
  ssh_key        = coalesce(local.ssh_key, tls_private_key.key.public_key_openssh)

  region_choice = {
    azure_region = local.azure_rg_location
  }

  deployment_choice = {
    azure_cred = {
      name      = var.az_cloud_credentials_name
      namespace = local.az_cloud_credentials_namespace
    }
  }

  os = {
    operating_system_version_choice = jsondecode(
      local.operating_system_version == null ? jsonencode({
        default_os_version = true
        }) : jsonencode({
        operating_system_version = local.operating_system_version
      })
    )
  }

  sw = {
    volterra_sw_version_choice = jsondecode(
      local.software_version == null ? jsonencode({
        default_sw_version = true
        }) : jsonencode({
        volterra_software_version = local.software_version
      })
    )
  }

  offline_survivability_mode = {
    offline_survivability_mode_choice = jsondecode(
      local.offline_survivability_mode ? jsonencode({
        enable_offline_survivability_mode = true
        }) : jsonencode({
        no_offline_survivability_mode = true
      })
    )
  }

  vnet = {
    choice = jsondecode(
      local.autogenerate_vnet ? jsonencode({
        new_vnet = {
          primary_ipv4 = local.vnet_cidr
          name_choice = {
            name = local.vnet_name
          }
        }
        }) : jsonencode({
        existing_vnet = {
          resource_group = local.vnet_resource_group
          vnet_name      = local.vnet_name
        }
      })
    )
  }

  logs_receiver_choice = jsondecode(
    local.log_receiver == null ? jsonencode({
      logs_streaming_disabled = true
      }) : jsonencode({
      log_receiver = {
        name      = local.log_receiver.name
        namespace = coalesce(try(local.log_receiver.namespace, null), "system")
      }
    })
  )

  worker_nodes_choice = jsondecode(
    local.worker_nodes_per_az > 0 ? jsonencode({
      nodes_per_az = local.worker_nodes_per_az
      }) : jsonencode({
      no_worker_nodes = true
    })
  )

  blocked_services_choice = jsondecode(
    local.block_all_services ? jsonencode({
      block_all_services = true
      }) : local.blocked_service != null ? jsonencode({
      blocked_services = {
        blocked_sevice = [{
          blocked_services_value_type_choice = {
            dns = try(local.blocked_service.dns, null)
            ssh = try(local.blocked_service.ssh, null)
          }
          network_type = try(
            can(tolist(local.blocked_service.network_type)) ? tolist(local.blocked_service.network_type) : [local.blocked_service.network_type],
            null
          )
        }]
      }
      }) : jsonencode({
      default_blocked_services = true
    })
  )

  site_type_choice = jsondecode(
    local.site_type == "ingress_gw" ? jsonencode({
      ingress_gw = {
        azure_certified_hw = "azure-byol-voltmesh"
        az_nodes = [
          for idx, az in local.master_nodes_az_names : {
            azure_az = az
            local_subnet = {
              choice = jsondecode(
                local.autogenerate_vnet ? jsonencode({
                  subnet_param = {
                    ipv4 = var.local_subnets[idx]
                  }
                  }) : jsonencode({
                  subnet = {
                    subnet_name = var.existing_local_subnets[idx]
                    resource_group_choice = {
                      subnet_resource_grp = local.vnet_resource_group
                    }
                  }
                })
              )
            }
          }
        ]
        performance_enhancement_mode = {
          perf_mode_choice = local.perf_mode_choice
        }
      }
      }) : jsonencode({
      ingress_egress_gw = {
        azure_certified_hw = "azure-byol-multi-nic-voltmesh"
        az_nodes = [
          for idx, az in local.master_nodes_az_names : {
            azure_az = az
            inside_subnet = {
              choice = jsondecode(
                local.autogenerate_vnet ? jsonencode({
                  subnet_param = {
                    ipv4 = var.inside_subnets[idx]
                  }
                  }) : jsonencode({
                  subnet = {
                    subnet_name = var.existing_inside_subnets[idx]
                    resource_group_choice = {
                      subnet_resource_grp = local.vnet_resource_group
                    }
                  }
                })
              )
            }
            outside_subnet = {
              choice = jsondecode(
                local.autogenerate_vnet ? jsonencode({
                  subnet_param = {
                    ipv4 = var.outside_subnets[idx]
                  }
                  }) : jsonencode({
                  subnet = {
                    subnet_name = var.existing_outside_subnets[idx]
                    resource_group_choice = {
                      subnet_resource_grp = local.vnet_resource_group
                    }
                  }
                })
              )
            }
          }
        ]

        hub_choice = {
          not_hub = true
        }

        network_policy_choice = jsondecode(
          length(var.enhanced_firewall_policies_list) > 0 ? jsonencode({
            active_enhanced_firewall_policies = {
              enhanced_firewall_policies = [
                for p in var.enhanced_firewall_policies_list : {
                  name      = p.name
                  namespace = coalesce(p.namespace, "system")
                }
              ]
            }
            }) : length(var.active_network_policies_list) > 0 ? jsonencode({
            active_network_policies = {
              network_policies = [
                for p in var.active_network_policies_list : {
                  name      = p.name
                  namespace = coalesce(p.namespace, "system")
                }
              ]
            }
            }) : jsonencode({
            no_network_policy = true
          })
        )

        forward_proxy_choice = jsondecode(
          local.forward_proxy_allow_all ? jsonencode({
            forward_proxy_allow_all = true
            }) : length(var.active_forward_proxy_policies_list) > 0 ? jsonencode({
            active_forward_proxy_policies = {
              forward_proxy_policies = [
                for p in var.active_forward_proxy_policies_list : {
                  name      = p.name
                  namespace = coalesce(p.namespace, "system")
                }
              ]
            }
            }) : jsonencode({
            no_forward_proxy = true
          })
        )

        global_network_choice = jsondecode(
          length(var.global_network_connections_list) > 0 ? jsonencode({
            global_network_list = {
              global_network_connections = [
                for c in var.global_network_connections_list : {
                  connection_choice = jsondecode(
                    c.sli_to_global_dr != null ? jsonencode({
                      sli_to_global_dr = {
                        global_vn = {
                          name      = c.sli_to_global_dr.global_vn.name
                          namespace = coalesce(c.sli_to_global_dr.global_vn.namespace, "system")
                        }
                      }
                      }) : jsonencode({
                      slo_to_global_dr = {
                        global_vn = {
                          name      = c.slo_to_global_dr.global_vn.name
                          namespace = coalesce(c.slo_to_global_dr.global_vn.namespace, "system")
                        }
                      }
                    })
                  )
                }
              ]
            }
            }) : jsonencode({
            no_global_network = true
          })
        )

        dc_cluster_group_choice = jsondecode(
          local.dc_cluster_group_inside_vn != null ? jsonencode({
            dc_cluster_group_inside_vn = {
              name      = local.dc_cluster_group_inside_vn.name
              namespace = coalesce(try(local.dc_cluster_group_inside_vn.namespace, null), "system")
            }
            }) : local.dc_cluster_group_outside_vn != null ? jsonencode({
            dc_cluster_group_outside_vn = {
              name      = local.dc_cluster_group_outside_vn.name
              namespace = coalesce(try(local.dc_cluster_group_outside_vn.namespace, null), "system")
            }
            }) : jsonencode({
            no_dc_cluster_group = true
          })
        )

        site_mesh_group_choice = jsondecode(
          local.sm_connection_public_ip ? jsonencode({
            sm_connection_public_ip = true
            }) : jsonencode({
            sm_connection_pvt_ip = true
          })
        )

        inside_static_route_choice = jsondecode(
          length(var.inside_static_route_list) > 0 ? jsonencode({
            inside_static_routes = {
              static_route_list = local.inside_static_routes_mapped
            }
            }) : jsonencode({
            no_inside_static_routes = true
          })
        )

        outside_static_route_choice = jsondecode(
          length(var.outside_static_route_list) > 0 ? jsonencode({
            outside_static_routes = {
              static_route_list = local.outside_static_routes_mapped
            }
            }) : jsonencode({
            no_outside_static_routes = true
          })
        )

        performance_enhancement_mode = {
          perf_mode_choice = local.perf_mode_choice
        }
      }
    })
  )

  lifecycle {
    ignore_changes = [labels]
  }
}

resource "time_sleep" "wait_30_seconds" {
  depends_on = [f5xc_azure_vnet_site.this]

  create_duration = "30s"
}

resource "f5xc_tf_params_action" "action_apply" {
  namespace       = f5xc_azure_vnet_site.this.namespace
  view_kind       = "azure_vnet_site"
  view_name       = f5xc_azure_vnet_site.this.name
  action          = ["APPLY"]
  wait_for_action = true

  depends_on = [
    f5xc_azure_vnet_site.this,
    time_sleep.wait_30_seconds,
  ]
}

locals {
  tf_output = f5xc_tf_params_action.action_apply.tf_output
  lines     = split("\n", trimspace(local.tf_output))
  output_map = {
    for line in local.lines :
    trimspace(element(split("=", line), 0)) => jsondecode(trimspace(element(split("=", line), 1)))
    if can(regex("=", line))
  }
}

data "azurerm_subnet" "existing_outside_subnets" {
  count = length(var.existing_outside_subnets)

  name                 = var.existing_outside_subnets[count.index]
  virtual_network_name = local.vnet_name
  resource_group_name  = local.vnet_resource_group
}

data "azurerm_subnet" "existing_local_subnets" {
  count = length(var.existing_local_subnets)

  name                 = var.existing_local_subnets[count.index]
  virtual_network_name = local.vnet_name
  resource_group_name  = local.vnet_resource_group
}

module "outside_nsg_rules" {
  count   = local.apply_outside_sg_rules ? 1 : 0
  source  = "f5devcentral/azure-vnet-site-networking/xc//modules/azure-nsg-rules"
  version = "0.0.4"

  resource_group_name         = local.azure_rg_name
  network_security_group_name = local.default_outside_sg_name
  outside_subnets             = local.autogenerate_vnet ? tolist(flatten([var.outside_subnets, var.local_subnets])) : tolist(flatten([data.azurerm_subnet.existing_outside_subnets[*].address_prefixes, data.azurerm_subnet.existing_local_subnets[*].address_prefixes]))

  depends_on = [
    f5xc_azure_vnet_site.this,
    f5xc_tf_params_action.action_apply,
  ]
}

data "azurerm_network_interface" "sli" {
  count = local.site_type == "ingress_egress_gw" ? local.master_nodes_in_az_count : 0

  name                = format("master-%d-sli", count.index)
  resource_group_name = local.azure_rg_name

  depends_on = [
    f5xc_azure_vnet_site.this,
    f5xc_tf_params_action.action_apply,
  ]
}

data "azurerm_network_interface" "slo" {
  count = local.master_nodes_in_az_count

  name                = format("master-%d-slo", count.index)
  resource_group_name = local.azure_rg_name

  depends_on = [
    f5xc_azure_vnet_site.this,
    f5xc_tf_params_action.action_apply,
  ]
}

data "azurerm_lb" "this" {
  count = !local.autogenerate_vnet && local.worker_nodes_per_az > 0 ? 1 : 0

  name                = local.output_map.azure_object_name
  resource_group_name = local.azure_rg_name

  depends_on = [
    f5xc_azure_vnet_site.this,
    f5xc_tf_params_action.action_apply,
  ]
}

resource "azurerm_route" "private_gw" {
  count = (length(var.existing_inside_rt_names) == local.master_nodes_in_az_count) ? local.master_nodes_in_az_count : 0

  name                   = format("xc-master-%d", count.index)
  resource_group_name    = local.vnet_resource_group
  route_table_name       = var.existing_inside_rt_names[count.index]
  address_prefix         = "0.0.0.0/0"
  next_hop_in_ip_address = local.worker_nodes_per_az > 0 ? data.azurerm_lb.this[0].private_ip_address : data.azurerm_network_interface.sli[count.index].private_ip_address
  next_hop_type          = "VirtualAppliance"

  depends_on = [
    f5xc_azure_vnet_site.this,
    f5xc_tf_params_action.action_apply,
  ]
}
