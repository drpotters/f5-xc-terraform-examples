resource "f5xc_discovery" "svc-discovery" {
  count      = tobool(var.xc_service_discovery) ? 1 : 0
  depends_on = [f5xc_tf_params_action.action_apply]
  name       = format("%s-sd-%s", local.project_prefix, local.build_suffix)
  namespace  = "system"

  discovery_choice = {
    discovery_k8s = {
      access_info = {
        config_type_choice = {
          kubeconfig_url = {
            secret_info_choice = {
              clear_secret_info = {
                url = "string:///${base64encode(local.kubeconfig)}"
              }
            }
          }
        }
      }
      publish_info = {
        publish_choice = {
          disable = true
        }
      }
    }
  }

  where = {
    ref_or_selector_choice = {
      site = {
        ref = [
          {
            name      = local.project_prefix
            namespace = "system"
          }
        ]
        network_type = ["VIRTUAL_NETWORK_SITE_LOCAL"]
      }
    }
  }
}
