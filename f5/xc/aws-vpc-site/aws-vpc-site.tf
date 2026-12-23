locals {
  site_name                                = ("" != var.prefix) ? format("%s-%s", var.prefix, var.name) : var.name
  aws_cloud_credentials_namespace          = ("" != coalesce(var.aws_cloud_credentials_namespace, "")) ? var.aws_cloud_credentials_namespace : "system"
  site_description                         = ("" != coalesce(var.site_description, "")) ? var.site_description : ""
  site_namespace                           = ("" != var.site_namespace) ? var.site_namespace : "system"
  tags                                     = ("" != var.tags) ? jsondecode(var.tags) : {}
  offline_survivability_mode               = ("" != var.offline_survivability_mode) ? tobool(var.offline_survivability_mode) : false
  software_version                         = ("" != coalesce(var.software_version, "")) ? var.software_version : null
  operating_system_version                 = ("" != coalesce(var.operating_system_version, "")) ? var.operating_system_version : null
  site_type                                = ("" != coalesce(var.site_type, "")) ? var.site_type : "ingress_gw"
  nodes_disk_size                          = ("" != var.nodes_disk_size) ? tonumber(var.nodes_disk_size) : 80
  ssh_key                                  = ("" != coalesce(var.ssh_key, "")) ? var.ssh_key : null
  instance_type                            = ("" != coalesce(var.instance_type, "")) ? var.instance_type : "t3.xlarge"
  jumbo                                    = ("" != var.jumbo) ? tobool(var.jumbo) : null
  direct_connect                           = ("" != var.direct_connect) ? jsondecode(var.direct_connect) : null
  egress_nat_gw                            = ("" != var.egress_nat_gw) ? jsondecode(var.egress_nat_gw) : null
  egress_virtual_private_gateway           = ("" != var.egress_virtual_private_gateway) ? jsondecode(var.egress_virtual_private_gateway) : null
  enable_internet_vip                      = ("" != var.enable_internet_vip) ? tobool(var.enable_internet_vip) : false
  allowed_vip_port                         = ("" != var.allowed_vip_port) ? jsondecode(var.allowed_vip_port) : { disable_allowed_vip_port = true }
  log_receiver                             = ("" != var.log_receiver) ? jsondecode(var.log_receiver) : null
  vpc_id                                   = ("" != coalesce(var.vpc_id, "")) ? var.vpc_id : null
  vpc_cidr                                 = ("" != coalesce(var.vpc_cidr, "")) ? var.vpc_cidr : null
  create_aws_vpc                           = ("" != var.create_aws_vpc) ? tobool(var.create_aws_vpc) : true
  custom_security_group                    = ("" != var.custom_security_group) ? jsondecode(var.custom_security_group) : null
  worker_nodes_per_az                      = ("" != var.worker_nodes_per_az) ? tonumber(var.worker_nodes_per_az) : 0
  block_all_services                       = ("" != var.block_all_services) ? tobool(var.block_all_services) : true
  blocked_service                          = ("" != var.blocked_service) ? jsondecode(var.blocked_service) : null
  dc_cluster_group_inside_vn               = ("" != var.dc_cluster_group_inside_vn) ? jsondecode(var.dc_cluster_group_inside_vn) : null
  dc_cluster_group_outside_vn              = ("" != var.dc_cluster_group_outside_vn) ? jsondecode(var.dc_cluster_group_outside_vn) : null
  forward_proxy_allow_all                  = ("" != var.forward_proxy_allow_all) ? tobool(var.forward_proxy_allow_all) : false
  sm_connection_public_ip                  = ("" != var.sm_connection_public_ip) ? tobool(var.sm_connection_public_ip) : true
  vpc_instance_tenancy                     = ("" != var.vpc_instance_tenancy) ? var.vpc_instance_tenancy : "default"
  vpc_enable_dns_hostnames                 = ("" != var.vpc_enable_dns_hostnames) ? tobool(var.vpc_enable_dns_hostnames) : true
  vpc_enable_dns_support                   = ("" != var.vpc_enable_dns_support) ? tobool(var.vpc_enable_dns_support) : true
  vpc_enable_network_address_usage_metrics = ("" != var.vpc_enable_network_address_usage_metrics) ? tobool(var.vpc_enable_network_address_usage_metrics) : false

  master_nodes_in_az_count = length(var.master_nodes_az_names)
  master_nodes_az_names    = var.master_nodes_az_names

  local_subnet_ids    = local.create_aws_vpc ? module.aws_vpc_network[0].local_subnet_ids : var.existing_local_subnets
  inside_subnet_ids   = local.create_aws_vpc ? module.aws_vpc_network[0].inside_subnet_ids : var.existing_inside_subnets
  outside_subnet_ids  = local.create_aws_vpc ? module.aws_vpc_network[0].outside_subnet_ids : var.existing_outside_subnets
  workload_subnet_ids = local.create_aws_vpc ? module.aws_vpc_network[0].workload_subnet_ids : var.existing_workload_subnets

  allowed_vip_port_choice = jsondecode(
    try(local.allowed_vip_port.custom_port_ranges, null) != null ? jsonencode({
      custom_ports = {
        port_ranges = local.allowed_vip_port.custom_port_ranges
      }
      }) : try(local.allowed_vip_port.use_http_https_port, false) ? jsonencode({
      use_http_https_port = true
      }) : try(local.allowed_vip_port.use_http_port, false) ? jsonencode({
      use_http_port = true
      }) : try(local.allowed_vip_port.use_https_port, false) ? jsonencode({
      use_https_port = true
      }) : jsonencode({
      disable_allowed_vip_port = true
    })
  )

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

  perf_mode_choice = jsondecode(
    local.jumbo == null ? jsonencode({ perf_mode_l7_enhanced = true }) : jsonencode({
      perf_mode_l3_enhanced = {
        perf_mode_choice = local.jumbo ? { jumbo = true } : { no_jumbo = true }
      }
    })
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
# AWS VPC Network
#-----------------------------------------------------

module "aws_vpc_network" {
  count = local.create_aws_vpc ? 1 : 0

  source  = "f5devcentral/aws-vpc-site-networking/xc"
  version = "0.0.6"

  name             = format("%s-vpc", local.site_name)
  az_names         = var.master_nodes_az_names
  vpc_cidr         = local.vpc_cidr
  local_subnets    = var.local_subnets
  outside_subnets  = var.outside_subnets
  inside_subnets   = var.inside_subnets
  workload_subnets = var.workload_subnets

  create_outside_default_route = false

  vpc_instance_tenancy                     = local.vpc_instance_tenancy
  vpc_enable_dns_hostnames                 = local.vpc_enable_dns_hostnames
  vpc_enable_dns_support                   = local.vpc_enable_dns_support
  vpc_enable_network_address_usage_metrics = local.vpc_enable_network_address_usage_metrics
}

#-----------------------------------------------------
# F5 XC AWS VPC Site
#-----------------------------------------------------

resource "f5xc_aws_vpc_site" "this" {
  name          = local.site_name
  description   = local.site_description
  namespace     = local.site_namespace
  labels        = local.tags
  aws_region    = var.aws_region
  instance_type = local.instance_type
  disk_size     = local.nodes_disk_size
  ssh_key       = coalesce(local.ssh_key, tls_private_key.key.public_key_openssh)

  deployment_choice = {
    aws_cred = {
      name      = var.aws_cloud_credentials_name
      namespace = local.aws_cloud_credentials_namespace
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

  vpc = {
    choice = {
      vpc_id = local.create_aws_vpc ? module.aws_vpc_network[0].vpc_id : local.vpc_id
    }
  }

  direct_connect_choice = jsondecode(
    local.direct_connect == null ? jsonencode({
      direct_connect_disabled = true
      }) : jsonencode({
      direct_connect_enabled = {
        asn_choice = try(local.direct_connect.auto_asn, false) ? {
          auto_asn = true
          } : {
          custom_asn = local.direct_connect.custom_asn
        }
        vif_choice = {
          standard_vifs = try(local.direct_connect.standard_vifs, true)
        }
      }
    })
  )

  egress_gateway_choice = jsondecode(
    local.egress_nat_gw != null ? jsonencode({
      egress_nat_gw = {
        choice = {
          nat_gw_id = local.egress_nat_gw.nat_gw_id
        }
      }
      }) : local.egress_virtual_private_gateway != null ? jsonencode({
      egress_virtual_private_gateway = {
        choice = {
          vgw_id = local.egress_virtual_private_gateway.vgw_id
        }
      }
      }) : jsonencode({
      egress_gateway_default = true
    })
  )

  internet_vip_choice = jsondecode(
    local.enable_internet_vip ? jsonencode({
      enable_internet_vip = true
      }) : jsonencode({
      disable_internet_vip = true
    })
  )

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

  security_group_choice = jsondecode(
    (local.custom_security_group == null && !local.create_aws_vpc) ? jsonencode({
      f5xc_security_group = true
      }) : jsonencode({
      custom_security_group = {
        inside_security_group_id  = try(local.custom_security_group.inside_security_group_id, null) != null ? local.custom_security_group.inside_security_group_id : (local.create_aws_vpc ? module.aws_vpc_network[0].inside_security_group_id : null)
        outside_security_group_id = try(local.custom_security_group.outside_security_group_id, null) != null ? local.custom_security_group.outside_security_group_id : (local.create_aws_vpc ? module.aws_vpc_network[0].outside_security_group_id : null)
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
            dns                = try(local.blocked_service.dns, null)
            ssh                = try(local.blocked_service.ssh, null)
            web_user_interface = try(local.blocked_service.web_user_interface, null)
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
        aws_certified_hw = "aws-byol-voltmesh"
        allowed_vip_port = {
          port_choice = local.allowed_vip_port_choice
        }
        az_nodes = [
          for idx, az in local.master_nodes_az_names : {
            aws_az_name = az
            local_subnet = {
              choice = {
                existing_subnet_id = local.local_subnet_ids[idx]
              }
            }
          }
        ]
        performance_enhancement_mode = {
          perf_mode_choice = local.perf_mode_choice
        }
      }
      }) : local.site_type == "app_stack" ? jsonencode({
      voltstack_cluster = {
        aws_certified_hw = "aws-byol-voltstack-combo"
        allowed_vip_port = {
          port_choice = local.allowed_vip_port_choice
        }
        az_nodes = [
          for idx, az in local.master_nodes_az_names : {
            aws_az_name = az
            local_subnet = {
              choice = {
                existing_subnet_id = local.local_subnet_ids[idx]
              }
            }
          }
        ]
        dc_cluster_group_choice = {
          no_dc_cluster_group = true
        }
        global_network_choice = local.global_network_choice
        k8s_cluster_choice = {
          no_k8s_cluster = true
        }
        network_policy_choice = local.network_policy_choice
        forward_proxy_choice  = local.forward_proxy_choice
        outside_static_route_choice = jsondecode(
          length(var.outside_static_route_list) > 0 ? jsonencode({
            outside_static_routes = {
              static_route_list = local.outside_static_routes_mapped
            }
            }) : jsonencode({
            no_outside_static_routes = true
          })
        )
        storage_class_choice = {
          default_storage = true
        }
        site_mesh_group_choice = jsondecode(
          local.sm_connection_public_ip ? jsonencode({
            sm_connection_public_ip = true
            }) : jsonencode({
            sm_connection_pvt_ip = true
          })
        )
      }
      }) : jsonencode({
      ingress_egress_gw = {
        aws_certified_hw = "aws-byol-multi-nic-voltmesh"
        allowed_vip_port = {
          port_choice = local.allowed_vip_port_choice
        }
        allowed_vip_port_sli = {
          port_choice = local.allowed_vip_port_choice
        }
        az_nodes = [
          for idx, az in local.master_nodes_az_names : {
            aws_az_name = az
            choice = {
              inside_subnet = {
                choice = {
                  existing_subnet_id = local.inside_subnet_ids[idx]
                }
              }
            }
            outside_subnet = {
              choice = {
                existing_subnet_id = local.outside_subnet_ids[idx]
              }
            }
            workload_subnet = {
              choice = {
                existing_subnet_id = local.workload_subnet_ids[idx]
              }
            }
          }
        ]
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
        global_network_choice = local.global_network_choice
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
        network_policy_choice = local.network_policy_choice
        forward_proxy_choice  = local.forward_proxy_choice
        site_mesh_group_choice = jsondecode(
          local.sm_connection_public_ip ? jsonencode({
            sm_connection_public_ip = true
            }) : jsonencode({
            sm_connection_pvt_ip = true
          })
        )
        performance_enhancement_mode = {
          perf_mode_choice = local.perf_mode_choice
        }
      }
    })
  )
}

resource "time_sleep" "wait_30_seconds" {
  depends_on = [f5xc_aws_vpc_site.this]

  create_duration = "30s"
}

resource "f5xc_tf_params_action" "action_apply" {
  namespace       = f5xc_aws_vpc_site.this.namespace
  view_kind       = "aws_vpc_site"
  view_name       = f5xc_aws_vpc_site.this.name
  action          = ["APPLY"]
  wait_for_action = true

  depends_on = [
    f5xc_aws_vpc_site.this,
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

data "aws_route_table" "local_route_tables" {
  count = length(local.local_subnet_ids)

  subnet_id = element(local.local_subnet_ids, count.index)
  depends_on = [
    f5xc_tf_params_action.action_apply
  ]
}

data "aws_route_table" "inside_route_tables" {
  count = length(local.inside_subnet_ids)

  subnet_id = element(local.inside_subnet_ids, count.index)
  depends_on = [
    f5xc_tf_params_action.action_apply
  ]
}

data "aws_route_table" "workload_route_tables" {
  count = length(local.workload_subnet_ids)

  subnet_id = element(local.workload_subnet_ids, count.index)
  depends_on = [
    f5xc_tf_params_action.action_apply
  ]
}

data "aws_route_table" "outside_route_tables" {
  count = length(local.outside_subnet_ids)

  subnet_id = element(local.outside_subnet_ids, count.index)
  depends_on = [
    f5xc_tf_params_action.action_apply
  ]
}
