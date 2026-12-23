# Create XC LB config
resource "f5xc_namespace" "this" {
  name        = local.namespace
  description = format("Namespace for %s", local.namespace)
}

resource "f5xc_healthcheck" "aws-hc" {
  name        = format("%s-aws-hc", local.name)
  namespace   = local.namespace
  description = format("Healthcheck for origin server %s", local.aws_origin_server)

  health_check_choice = {
    http_health_check = {
      path = "/"
      host_header_choice = {
        host_header = local.app_domain
      }
      expected_status_codes = ["200"]
    }
  }

  unhealthy_threshold = 1
  healthy_threshold   = 3
  interval            = 10
  timeout             = 5
  depends_on          = [f5xc_namespace.this]
}

resource "f5xc_origin_pool" "aws-op" {
  name        = format("%s-xcop-aws", local.name)
  namespace   = local.namespace
  description = format("Origin pool pointing to origin server %s", local.aws_origin_server)

  origin_servers = local.dns_origin_pool ? [
    {
      choice = {
        private_ip = {
          network_choice = {
            outside_network = true
          }
          private_ip_choice = {
            ip = local.aws_service_endpoint_ip
          }
          site_locator = {
            choice = {
              site = {
                namespace = "system"
                name      = local.aws_site_name
              }
            }
          }
        }
      }
    }
  ] : []

  healthcheck = [
    {
      name      = f5xc_healthcheck.aws-hc.name
      namespace = local.namespace
    }
  ]

  tls_choice = {
    no_tls = true
  }

  port_choice = {
    port = tonumber(local.aws_origin_port)
  }

  upstream_conn_pool_reuse_type = {
    map_downstream_to_upstream_conn_pool_type_choice = {
      enable_conn_pool_reuse = true
    }
  }

  endpoint_selection     = ["LOCAL_PREFERRED"]
  loadbalancer_algorithm = ["LB_OVERRIDE"]

  depends_on = [f5xc_namespace.this]
}

resource "f5xc_origin_pool" "azure-op" {
  name        = format("%s-xcop-azure", local.name)
  namespace   = local.namespace
  description = format("Origin pool pointing to origin server %s", local.aws_origin_server)

  origin_servers = local.dns_origin_pool ? [
    {
      choice = {
        private_ip = {
          network_choice = {
            outside_network = true
          }
          private_ip_choice = {
            ip = local.azure_service_endpoint_ip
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
  ] : []

  lifecycle {
    # Force replacement of the origin_pool any time the IP in the cloud provider changes
    replace_triggered_by = [kubernetes_service.app2.status[0].load_balancer[0].ingress[0].ip]
  }

  depends_on = [f5xc_namespace.this]

  tls_choice = {
    no_tls = true
  }

  port_choice = {
    port = tonumber(local.aks_origin_port)
  }

  upstream_conn_pool_reuse_type = {
    map_downstream_to_upstream_conn_pool_type_choice = {
      enable_conn_pool_reuse = true
    }
  }

  endpoint_selection     = ["LOCAL_PREFERRED"]
  loadbalancer_algorithm = ["LB_OVERRIDE"]
}

resource "f5xc_app_type" "app-type" {
  count     = length(local.xc_app_type) != 0 ? 1 : 0
  name      = format("%s-app-type", local.name)
  namespace = "shared"

  features = [
    {
      type = ["USER_BEHAVIOR_ANALYSIS"]
    }
  ]

  business_logic_markup_setting = {
    learn_from_redirect_traffic_choice = {
      enable = true
    }
  }
}

resource "f5xc_api_definition" "api-def" {
  count      = local.xc_api_pro ? 1 : 0
  name       = format("%s-api-def", local.name)
  namespace  = local.namespace
  depends_on = [f5xc_namespace.this]
}

resource "f5xc_malicious_user_mitigation" "mud-mitigation" {
  count      = contains(local.xc_app_type, "mud") ? 1 : 0
  name       = format("%s-mud-mit", local.name)
  namespace  = local.namespace
  depends_on = [f5xc_namespace.this]

  mitigation_type = {
    rules = [
      {
        threat_level = {
          threat_level_choice = {
            low = true
          }
        }
        mitigation_action = {
          mitigation_action_choice = {
            javascript_challenge = true
          }
        }
      },
      {
        threat_level = {
          threat_level_choice = {
            medium = true
          }
        }
        mitigation_action = {
          mitigation_action_choice = {
            captcha_challenge = true
          }
        }
      },
      {
        threat_level = {
          threat_level_choice = {
            high = true
          }
        }
        mitigation_action = {
          mitigation_action_choice = {
            block_temporarily = true
          }
        }
      },
    ]
  }
}

resource "f5xc_http_loadbalancer" "lb_https" {
  name      = format("%s-xclb", local.name)
  namespace = local.namespace
  labels = {
    "ves.io/app_type" = length(local.xc_app_type) != 0 ? f5xc_app_type.app-type[0].name : null
  }
  description = format("HTTPS loadbalancer object for %s origin server", local.name)
  domains     = [local.app_domain]

  advertise_choice = {
    advertise_on_public_default_vip = true
  }

  default_route_pools = [
    {
      pool_choice = {
        pool = {
          name      = f5xc_origin_pool.aws-op.name
          namespace = local.namespace
        }
      }
      weight = 1
    }
  ]

  routes = [
    {
      choice = {
        simple_route = {
          http_method = ["ANY"]
          path = {
            path_match_choice = {
              prefix = "/api"
            }
          }
          origin_pools = [
            {
              pool_choice = {
                pool = {
                  name      = f5xc_origin_pool.azure-op.name
                  namespace = local.namespace
                }
              }
              weight = 1
            }
          ]
        }
      }
    }
  ]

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

  waf_choice = jsondecode(
    local.xc_waf ? jsonencode({
      app_firewall = {
        name      = local.xc_waf_policy_name
        namespace = "shared"
      }
      }) : jsonencode({
      disable_waf = true
    })
  )

  hash_policy_choice = {
    source_ip_stickiness = true
  }

  service_policy_choice = {
    service_policies_from_namespace = true
  }

  user_id_choice = {
    user_id_client_ip = true
  }

  # API Protection Configuration
  api_discovery_choice = jsondecode(
    local.xc_api_disc ? jsonencode({
      enable_api_discovery = {
        learn_from_redirect_traffic_choice = {
          enable_learn_from_redirect_traffic = true
        }
      }
      }) : jsonencode({
      disable_api_discovery = true
    })
  )

  api_testing_choice = {
    disable_api_testing = true
  }

  api_definition_choice = jsondecode(
    local.xc_api_pro ? jsonencode({
      api_specification = {
        api_definition = {
          name      = f5xc_api_definition.api-def[0].name
          namespace = f5xc_api_definition.api-def[0].namespace
        }
      }
      }) : jsonencode({
      disable_api_definition = true
    })
  )

  api_protection_rules = local.xc_api_pro ? {
    api_groups_rules = [
      {
        metadata = {
          name = format("%s-apip-deny-rule", local.name)
        }
        action = {
          action_choice = {
            deny = true
          }
        }
        base_path = "/api"
        api_group = join("-", ["ves-io-api-def", f5xc_api_definition.api-def[0].name, "all-operations"])
      },
      {
        metadata = {
          name = format("%s-apip-allow-rule", local.name)
        }
        action = {
          action_choice = {
            allow = true
          }
        }
        base_path = "/"
      },
    ]
  } : null

  # BOT Configuration
  bot_defense_choice = jsondecode(
    local.xc_bot_def ? jsonencode({
      bot_defense = {
        policy = {
          javascript_mode = ["ASYNC_JS_NO_CACHING"]
          java_script_choice = {
            js_insert_all_pages = {
              javascript_location = ["AFTER_HEAD"]
            }
          }
          mobile_sdk_choice = {
            disable_mobile_sdk = true
          }
          js_download_path = "/common.js"
          protected_app_endpoints = [
            {
              metadata = {
                name = format("%s-bot-rule", local.name)
              }
              http_methods = ["METHOD_POST", "METHOD_PUT"]
              mitigation = {
                action_type_choice = {
                  block = {
                    body = "string:///WW91ciByZXF1ZXN0IHdhcyBCTE9DS0VEID4uPAo="
                  }
                }
              }
              path = {
                path_match_choice = {
                  path = "/trading/login.php"
                }
              }
              flow_label_choice = {
                flow_label = {
                  flow_label_choice = {
                    authentication = {
                      label_choice = {
                        login = true
                      }
                    }
                  }
                }
              }
            }
          ]
        }
        regional_endpoint = ["US"]
        timeout           = 1000
      }
      }) : jsonencode({
      disable_bot_defense = true
    })
  )

  # DDoS Configuration
  ddos_mitigation_rules = local.xc_ddos_def ? [
    {
      metadata = {
        name = format("%s-ddos-rule", local.name)
      }
      mitigation_action_choice = {
        block = true
      }
      mitigation_choice = {
        ddos_client_source = {
          country_list = ["COUNTRY_KP"]
        }
      }
    }
  ] : null

  # Common Security Controls
  rate_limit_choice = {
    disable_rate_limit = true
  }

  malicious_user_detection_choice = jsondecode(
    local.xc_mud ? jsonencode({ enable_malicious_user_detection = true }) : jsonencode({ disable_malicious_user_detection = true })
  )

  challenge_type_choice = jsondecode(
    contains(local.xc_app_type, "mud") && local.xc_multi_lb ? jsonencode({
      policy_based_challenge = {
        malicious_user_mitigation_choice = {
          malicious_user_mitigation = {
            namespace = f5xc_malicious_user_mitigation.mud-mitigation[0].namespace
            name      = f5xc_malicious_user_mitigation.mud-mitigation[0].name
          }
        }
      }
      }) : local.xc_mud ? jsonencode({
      policy_based_challenge = {
        js_challenge_parameters_choice = {
          default_js_challenge_parameters = true
        }
        captcha_challenge_parameters_choice = {
          default_captcha_challenge_parameters = true
        }
        malicious_user_mitigation_choice = {
          default_mitigation_settings = true
        }
        challenge_choice = {
          no_challenge = true
        }
        rule_list = {
          rules = []
        }
      }
      }) : jsonencode({
      no_challenge = true
    })
  )
}
