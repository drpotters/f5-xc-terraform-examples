# F5 XC Enhanced Firewall Policy allows traffic ingress with specific AWS specific tag "prefix" with value "my-mcn-demo"
# Also allow well known CIDR blocks. This will eventually be less favorable by additional provider tagging support.

resource "f5xc_enhanced_firewall_policy" "mcn_nc_efp" {
  name      = format("%s-enh-fw-pol", local.name)
  namespace = "system"

  rule_choice = {
    rule_list = {
      rules = [
        {
          metadata = {
            name = "allow-all-egress"
          }

          action_choice = {
            allow = true
          }

          source_choice = {
            source_prefix_list = {
              prefixes = [
                local.aws_vpc_cidr,       # AWS
                local.azure_vnet_cidr,    # Azure
                local.gcp_vnet_proxy_cird # GCP
              ]
            }
          }

          destination_choice = {
            outside_destinations = true
          }

          traffic_choice = {
            all_traffic = true
          }

          label_matcher = {
            keys = []
          }

          advanced_action = {
            action = ["LOG"]
          }
        },
        {
          metadata = {
            name = "allow-azure-to-aws"
          }

          action_choice = {
            allow = true
          }

          advanced_action = {
            action = ["LOG"]
          }

          source_choice = {
            source_prefix_list = {
              prefixes = [local.azure_vnet_cidr]
            }
          }

          destination_choice = {
            destination_prefix_list = {
              prefixes = [local.aws_vpc_cidr]
            }
          }

          traffic_choice = {
            applications = {
              applications = [
                "APPLICATION_HTTP",
                "APPLICATION_DNS"
              ]
            }
          }

          label_matcher = {
            keys = []
          }
        },
        {
          metadata = {
            name = "allow-aws-to-azure"
          }

          action_choice = {
            allow = true
          }

          advanced_action = {
            action = ["LOG"]
          }

          source_choice = {
            source_prefix_list = {
              prefixes = [local.aws_vpc_cidr]
            }
          }

          destination_choice = {
            destination_prefix_list = {
              prefixes = [local.azure_vnet_cidr]
            }
          }

          traffic_choice = {
            applications = {
              applications = [
                "APPLICATION_HTTP",
                "APPLICATION_DNS"
              ]
            }
          }

          label_matcher = {
            keys = []
          }
        },
        {
          metadata = {
            name = "deny-all"
          }

          action_choice = {
            deny = true
          }

          advanced_action = {
            action = ["LOG"]
          }

          label_matcher = {
            keys = []
          }
        },
      ]
    }
  }
}
