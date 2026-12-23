resource "f5xc_cloud_credentials" "azure_cred" {
  count     = tobool(var.az_ce_site) ? 1 : 0
  name      = format("%s-az-creds-%s", local.project_prefix, local.build_suffix)
  namespace = "system"

  cloud_choice = {
    azure_client_secret = {
      client_id = var.azure_service_principal_appid
      client_secret = {
        secret_info_choice = {
          clear_secret_info = {
            url = "string:///${base64encode(var.azure_service_principal_password)}"
          }
        }
      }
      subscription_id = var.azure_subscription_id
      tenant_id       = var.azure_subscription_tenant_id
    }
  }
}

resource "f5xc_azure_vnet_site" "azure_vnet_site" {
  count          = tobool(var.az_ce_site) ? 1 : 0
  name           = local.project_prefix
  namespace      = "system"
  resource_group = format("%s-rg-xc-%s", local.project_prefix, local.build_suffix)
  disk_size      = 80
  machine_type   = var.azure_xc_machine_type
  ssh_key        = var.ssh_key

  region_choice = {
    azure_region = local.azure_region
  }

  blocked_services_choice = {
    default_blocked_services = true
  }

  deployment_choice = {
    azure_cred = {
      name      = f5xc_cloud_credentials.azure_cred[0].name
      namespace = "system"
    }
  }

  logs_receiver_choice = {
    logs_streaming_disabled = true
  }

  site_type_choice = {
    ingress_gw = {
      azure_certified_hw = "azure-byol-voltmesh"
      az_nodes = [
        {
          azure_az = "1"
          local_subnet = {
            choice = {
              subnet = {
                subnet_name = local.subnet_name
                resource_group_choice = {
                  vnet_resource_group = true
                }
              }
            }
          }
        }
      ]
    }
  }

  vnet = {
    choice = {
      existing_vnet = {
        resource_group = local.resource_group_name
        vnet_name      = local.vnet_name
      }
    }
  }

  lifecycle {
    ignore_changes = [labels]
  }
}

resource "null_resource" "validation-wait" {
  count = tobool(var.az_ce_site) ? 1 : 0
  provisioner "local-exec" {
    command = "sleep 70"
  }
}

resource "f5xc_tf_params_action" "action_apply" {
  count           = tobool(var.az_ce_site) ? 1 : 0
  depends_on      = [null_resource.validation-wait]
  namespace       = f5xc_azure_vnet_site.azure_vnet_site[0].namespace
  view_name       = f5xc_azure_vnet_site.azure_vnet_site[0].name
  view_kind       = "azure_vnet_site"
  action          = ["APPLY"]
  wait_for_action = true
}
