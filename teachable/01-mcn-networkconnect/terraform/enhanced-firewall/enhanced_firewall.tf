locals {
  enhanced_firewall_policy_name      = ("" != var.prefix) ? format("%s-%s", var.prefix, var.name) : var.name
  enhanced_firewall_policy_namespace = "system"
}

resource "f5xc_enhanced_firewall_policy" "aws_fw_rules" {
  name      = local.enhanced_firewall_policy_name
  namespace = local.enhanced_firewall_policy_namespace

  rule_choice = {
    rule_list = {
      rules = [
        {
          metadata = {
            name = "allow-ingress-web"
          }

          action_choice = {
            allow = true
          }

          source_choice = {
            all_sources = true
          }

          destination_choice = {
            destination_aws_vpc_ids = {
              vpc_id = [var.aws_vpc_id]
            }
          }

          traffic_choice = {
            applications = {
              applications = ["APPLICATION_HTTP", "APPLICATION_HTTPS"]
            }
          }
        },
        {
          metadata = {
            name = "allow-egress-all"
          }

          action_choice = {
            allow = true
          }

          source_choice = {
            source_aws_vpc_ids = {
              vpc_id = [var.aws_vpc_id]
            }
          }

          destination_choice = {
            all_destinations = true
          }
        },
        {
          metadata = {
            name = "deny-other"
          }

          action_choice = {
            deny = true
          }

          source_choice = {
            all_sources = true
          }

          destination_choice = {
            destination_aws_vpc_ids = {
              vpc_id = [var.aws_vpc_id]
            }
          }
        },
      ]
    }
  }
}
