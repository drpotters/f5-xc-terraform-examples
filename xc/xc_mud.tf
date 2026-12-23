resource "f5xc_app_setting" "mud-app-settings" {
  count     = contains(coalesce(var.xc_app_type, []), "mud") ? 1 : 0
  name      = format("%s-mud-app-set-%s", local.project_prefix, local.build_suffix)
  namespace = var.xc_namespace

  app_type_settings = [
    {
      app_type_ref = [
        {
          name      = f5xc_app_type.app-type[0].name
          namespace = f5xc_app_type.app-type[0].namespace
        }
      ]

      business_logic_markup_setting = {
        learn_from_namespace_choice = {
          enable = true
        }
      }

      user_behavior_analysis_setting = {
        learn_from_namespace_choice = {
          enable_learning = true
        }

        malicious_user_detection_choice = {
          enable_detection = {
            cooling_off_period_setting_choice = {
              cooling_off_period = 30
            }

            failed_login_activity_choice = {
              include_failed_login_activity = {
                login_failures_threshold = 10
              }
            }

            forbidden_activity_choice = {
              include_forbidden_activity = {
                forbidden_requests_threshold = 10
              }
            }

            ip_reputation_choice = {
              include_ip_reputation = true
            }

            waf_activity_choice = {
              include_waf_activity = true
            }
          }
        }
      }
    }
  ]
}

resource "f5xc_malicious_user_mitigation" "mud-mitigation" {
  count     = contains(coalesce(var.xc_app_type, []), "mud") ? 1 : 0
  name      = format("%s-mud-mit-%s", local.project_prefix, local.build_suffix)
  namespace = var.xc_namespace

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
