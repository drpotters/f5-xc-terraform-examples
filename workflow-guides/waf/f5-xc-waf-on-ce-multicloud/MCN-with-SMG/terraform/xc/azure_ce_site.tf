resource "f5xc_cloud_credentials" "azure_cred" {
  name      = format("%s-azure-credentials", local.project_prefix)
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
  name           = format("%s-az-site-%s", local.project_prefix, local.build_suffix)
  namespace      = "system"
  labels         = local.commonLabels
  resource_group = format("%s-az-rgroup-%s", local.project_prefix, local.build_suffix)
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
      name      = f5xc_cloud_credentials.azure_cred.name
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
                subnet_name = local.azure_subnet_name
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
        resource_group = local.azure_resource_group
        vnet_name      = local.azure_vnet_name
      }
    }
  }
}

resource "null_resource" "validation-wait" {
  depends_on = [f5xc_azure_vnet_site.azure_vnet_site, f5xc_site_mesh_group.smg]
  provisioner "local-exec" {
    command = "sleep 70"
  }
}

resource "f5xc_tf_params_action" "action_apply" {
  depends_on      = [null_resource.validation-wait]
  namespace       = f5xc_azure_vnet_site.azure_vnet_site.namespace
  view_name       = f5xc_azure_vnet_site.azure_vnet_site.name
  view_kind       = "azure_vnet_site"
  action          = ["APPLY"]
  wait_for_action = true
}
