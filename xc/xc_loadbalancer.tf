# Wait for CE site creation
resource "null_resource" "wait_for_site" {
  count      = tobool(var.az_ce_site) ? 1 : 0
  depends_on = [f5xc_tf_params_action.action_apply]
}

resource "null_resource" "wait_for_ekssite" {
  count      = tobool(var.eks_ce_site) ? 1 : 0
  depends_on = [f5xc_registration_approval.k8s-ce, f5xc_registration_approval.gcp-ce]
}

resource "null_resource" "wait_for_aws_ce_site" {
  count      = tobool(var.aws_ce_site) ? 1 : 0
  depends_on = [f5xc_tf_params_action.example]
}

# Create XC LB config
resource "f5xc_origin_pool" "op" {
  depends_on = [
    null_resource.wait_for_site,
    null_resource.check_site_status_cert,
    null_resource.wait_for_ekssite,
    null_resource.wait_for_aws_ce_site,
    f5xc_namespace.this,
  ]
  name        = format("%s-xcop-%s", local.project_prefix, local.build_suffix)
  namespace   = var.xc_namespace
  description = format("Origin pool pointing to origin server %s", local.origin_server)

  origin_servers = concat(
    local.dns_origin_pool ? [
      {
        choice = {
          public_name = {
            dns_name = local.origin_server
          }
        }
      }
    ] : [],
    !local.dns_origin_pool && !tobool(var.k8s_pool) && !tobool(var.ip_address_on_site_pool) ? [
      {
        choice = jsondecode(
          !tobool(var.gcp_ce_site) ? jsonencode({
            public_ip = {
              public_ip_choice = {
                ip = local.origin_server
              }
            }
            }) : jsonencode({
            private_ip = {
              private_ip_choice = {
                ip = local.origin_server
              }
              network_choice = {
                outside_network = true
              }
              site_locator = {
                choice = {
                  site = {
                    name      = coalesce(var.site_name, local.project_prefix)
                    namespace = "system"
                  }
                }
              }
            }
          })
        )
      }
    ] : [],
    tobool(var.k8s_pool) ? [
      {
        choice = {
          k8s_service = {
            service_info_choice = {
              service_name = var.serviceName
            }
            network_choice = {
              vk8s_networks = true
            }
            site_locator = {
              choice = {
                site = {
                  name      = coalesce(var.site_name, local.project_prefix)
                  namespace = "system"
                }
              }
            }
          }
        }
      }
    ] : [],
    tobool(var.ip_address_on_site_pool) ? [
      {
        choice = {
          private_ip = {
            network_choice = {
              outside_network = true
            }
            private_ip_choice = {
              ip = local.origin_server
            }
            site_locator = {
              choice = {
                site = {
                  name      = coalesce(var.site_name, local.project_prefix)
                  namespace = "system"
                }
              }
            }
          }
        }
      }
    ] : [],
  )

  tls_choice = {
    no_tls = true
  }

  port_choice = {
    port = tonumber(tobool(var.k8s_pool) ? var.serviceport : local.origin_port)
  }

  upstream_conn_pool_reuse_type = {
    map_downstream_to_upstream_conn_pool_type_choice = {
      enable_conn_pool_reuse = true
    }
  }

  endpoint_selection     = ["LOCAL_PREFERRED"]
  loadbalancer_algorithm = ["LB_OVERRIDE"]
}

resource "f5xc_http_loadbalancer" "lb_https" {
  depends_on = [f5xc_origin_pool.op, f5xc_tf_params_action.apply_gcp_vpc]
  name       = format("%s-xclb-%s", local.project_prefix, local.build_suffix)
  namespace  = var.xc_namespace
  labels = {
    "ves.io/app_type" = length(coalesce(var.xc_app_type, [])) != 0 ? f5xc_app_type.app-type[0].name : null
  }
  description = format("HTTP loadbalancer object for %s origin server", local.project_prefix)
  domains     = [var.app_domain]

  advertise_choice = jsondecode(
    tobool(var.advertise_sites) ? jsonencode({
      advertise_custom = {
        advertise_where = [
          {
            choice = {
              site = {
                site = {
                  name      = coalesce(var.gke_site_name, var.site_name, local.project_prefix)
                  namespace = "system"
                }
                network = ["SITE_NETWORK_INSIDE_AND_OUTSIDE"]
              }
            }
          }
        ]
      }
      }) : jsonencode({
      advertise_on_public_default_vip = true
    })
  )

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

  loadbalancer_type_choice = jsondecode(
    tobool(var.http_only) ? jsonencode({
      http = {
        dns_volterra_managed = tobool(var.xc_delegation)
        port_choice = {
          port = 80
        }
      }
      }) : jsonencode({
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
    })
  )

  data_guard_rules = tobool(var.xc_data_guard) ? [
    {
      metadata = {
        name = format("%s-data-guard-%s", local.project_prefix, local.build_suffix)
      }
      action_choice = {
        apply_data_guard = true
      }
      domain_choice = {
        any_domain = true
      }
      path = {
        path_match_choice = {
          prefix = "/"
        }
      }
    }
  ] : null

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

  # API Protection Configuration
  api_discovery_choice = jsondecode(
    tobool(var.xc_api_disc) ? jsonencode({
      enable_api_discovery = {
        learn_from_redirect_traffic_choice = {
          enable_learn_from_redirect_traffic = true
        }
        discovered_api_settings = {
          purge_duration_for_inactive_discovered_apis = 5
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
    tobool(var.xc_api_pro) ? jsonencode({
      api_specification = {
        api_definition = {
          name      = f5xc_api_definition.api-def[0].name
          namespace = f5xc_api_definition.api-def[0].namespace
          tenant    = var.xc_tenant
        }
        validation_target_choice = jsondecode(
          !tobool(var.xc_api_val) ? jsonencode({
            validation_disabled = true
            }) : tobool(var.xc_api_val_all) ? jsonencode({
            validation_all_spec_endpoints = {
              validation_mode = {
                validation_mode_choice = jsondecode(
                  tobool(var.xc_api_val_active) ? jsonencode({
                    validation_mode_active = {
                      request_validation_properties = var.xc_api_val_properties
                      validation_enforcement_type_choice = jsondecode(
                        tobool(var.enforcement_block) ? jsonencode({
                          enforcement_block = true
                          }) : jsonencode({
                          enforcement_report = true
                        })
                      )
                    }
                    }) : jsonencode({
                    skip_validation = true
                  })
                )
                response_validation_mode_choice = jsondecode(
                  tobool(var.xc_resp_val_active) ? jsonencode({
                    response_validation_mode_active = {
                      response_validation_properties = var.xc_resp_val_properties
                      validation_enforcement_type_choice = jsondecode(
                        tobool(var.enforcement_block) ? jsonencode({
                          enforcement_block = true
                          }) : jsonencode({
                          enforcement_report = true
                        })
                      )
                    }
                    }) : jsonencode({
                    skip_response_validation = true
                  })
                )
              }
              fall_through_mode = {
                fall_through_mode_choice = jsondecode(
                  tobool(var.fall_through_mode_allow) ? jsonencode({
                    fall_through_mode_allow = true
                    }) : jsonencode({
                    fall_through_mode_custom = {
                      open_api_validation_rules = [
                        {
                          metadata = {
                            name = format("%s-apip-fall-through-report-%s", local.project_prefix, local.build_suffix)
                          }
                          action_choice = {
                            action_report = true
                          }
                          condition_type_choice = {
                            base_path = "/"
                          }
                        }
                      ]
                    }
                  })
                )
              }
              settings = {
                oversized_body_choice = {
                  oversized_body_fail_validation = true
                }
                property_validation_settings_choice = {
                  property_validation_settings_custom = {
                    query_parameters = {
                      additional_parameters_choice = {
                        disallow_additional_parameters = true
                      }
                    }
                  }
                }
              }
            }
            }) : tobool(var.xc_api_val_custom) ? jsonencode({
            validation_custom_list = {
              open_api_validation_rules = [
                {
                  metadata = {
                    name = format("%s-apip-val-rule-block-%s", local.project_prefix, local.build_suffix)
                  }
                  condition_type_choice = {
                    base_path = "/"
                  }
                  domain_choice = {
                    any_domain = true
                  }
                  validation_mode = {
                    validation_mode_choice = jsondecode(
                      tobool(var.xc_api_val_active) ? jsonencode({
                        validation_mode_active = {
                          request_validation_properties = var.xc_api_val_properties
                          validation_enforcement_type_choice = jsondecode(
                            tobool(var.enforcement_block) ? jsonencode({
                              enforcement_block = true
                              }) : jsonencode({
                              enforcement_report = true
                            })
                          )
                        }
                        }) : jsonencode({
                        skip_validation = true
                      })
                    )
                    response_validation_mode_choice = jsondecode(
                      tobool(var.xc_resp_val_active) ? jsonencode({
                        response_validation_mode_active = {
                          response_validation_properties = var.xc_resp_val_properties
                          validation_enforcement_type_choice = jsondecode(
                            tobool(var.enforcement_block) ? jsonencode({
                              enforcement_block = true
                              }) : jsonencode({
                              enforcement_report = true
                            })
                          )
                        }
                        }) : jsonencode({
                        skip_response_validation = true
                      })
                    )
                  }
                }
              ]
              fall_through_mode = {
                fall_through_mode_choice = jsondecode(
                  tobool(var.fall_through_mode_allow) ? jsonencode({
                    fall_through_mode_allow = true
                    }) : jsonencode({
                    fall_through_mode_custom = {
                      open_api_validation_rules = [
                        {
                          metadata = {
                            name = format("%s-apip-fall-through-report-%s", local.project_prefix, local.build_suffix)
                          }
                          action_choice = {
                            action_report = true
                          }
                          condition_type_choice = {
                            base_path = "/"
                          }
                        }
                      ]
                    }
                  })
                )
              }
              settings = {
                oversized_body_choice = {
                  oversized_body_fail_validation = true
                }
                property_validation_settings_choice = {
                  property_validation_settings_custom = {
                    query_parameters = {
                      additional_parameters_choice = {
                        disallow_additional_parameters = true
                      }
                    }
                  }
                }
              }
            }
            }) : jsonencode({
            validation_disabled = true
          })
        )
      }
      }) : jsonencode({
      disable_api_definition = true
    })
  )

  api_protection_rules = tobool(var.xc_api_pro) ? {
    api_groups_rules = [
      {
        metadata = {
          name = format("%s-apip-deny-rule-%s", local.project_prefix, local.build_suffix)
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
          name = format("%s-apip-allow-rule-%s", local.project_prefix, local.build_suffix)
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

  jwt_validation = tobool(var.xc_jwt_val) ? {
    target = {
      target_choice = {
        all_endpoint = true
      }
    }
    token_location = {
      token_location_choice = {
        bearer_token = true
      }
    }
    action = {
      action_choice = jsondecode(
        tobool(var.jwt_val_block) ? jsonencode({ block = true }) : jsonencode({ report = true })
      )
    }
    jwks_configuration_choice = {
      jwks_config = {
        cleartext = "string:///${var.jwks}"
      }
    }
    reserved_claims = {
      issuer_validation_choice = {
        issuer = var.iss_claim
      }
      audience_validation_choice = {
        audience_disable = true
      }
      validate_period_choice = jsondecode(
        tobool(var.val_period_enable) ? jsonencode({ validate_period_enable = true }) : jsonencode({ validate_period_disable = true })
      )
    }
  } : null

  # BOT Configuration
  bot_defense_choice = jsondecode(
    tobool(var.xc_bot_def) ? jsonencode({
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
                name = format("%s-bot-rule-%s", local.project_prefix, local.build_suffix)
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
  ddos_mitigation_rules = tobool(var.xc_ddos_pro) ? [
    {
      metadata = {
        name = format("%s-ddos-rule-%s", local.project_prefix, local.build_suffix)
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
    tobool(var.xc_mud) ? jsonencode({ enable_malicious_user_detection = true }) : jsonencode({ disable_malicious_user_detection = true })
  )

  challenge_type_choice = jsondecode(
    contains(coalesce(var.xc_app_type, []), "mud") && tobool(var.xc_multi_lb) ? jsonencode({
      policy_based_challenge = {
        malicious_user_mitigation_choice = {
          malicious_user_mitigation = {
            namespace = f5xc_malicious_user_mitigation.mud-mitigation[0].namespace
            name      = f5xc_malicious_user_mitigation.mud-mitigation[0].name
          }
        }
      }
      }) : tobool(var.xc_mud) ? jsonencode({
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

  more_option = var.vk8s ? {
    idle_timeout = 300000
  } : null
}
