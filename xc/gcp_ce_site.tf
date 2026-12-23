variable "gcp_instance_type" {
  default = "n1-standard-4"
}

resource "f5xc_cloud_credentials" "gcp_cred" {
  count     = tobool(var.gcp_ce_site) ? 1 : 0
  name      = "${local.project_prefix}-gcp-credentials"
  namespace = "system"

  cloud_choice = {
    gcp_cred_file = {
      credential_file = {
        secret_info_choice = {
          clear_secret_info = {
            url = format("string:///%s", base64encode(var.GOOGLE_CREDENTIALS))
          }
        }
      }
    }
  }
}

resource "f5xc_gcp_vpc_site" "site" {
  count         = tobool(var.gcp_ce_site) ? 1 : 0
  name          = var.site_name
  namespace     = "system"
  ssh_key       = var.ssh_key
  gcp_region    = local.gcp_region
  instance_type = var.gcp_instance_type

  deployment_choice = {
    cloud_credentials = {
      name      = f5xc_cloud_credentials.gcp_cred[0].name
      namespace = "system"
    }
  }

  site_type_choice = {
    ingress_gw = {
      gcp_certified_hw = "gcp-byol-voltmesh"
      gcp_zone_names   = ["${local.gcp_region}-a"]
      node_number      = 1
      local_network = {
        choice = {
          existing_network = {
            name = local.vpc_name
          }
        }
      }
      local_subnet = {
        choice = {
          existing_subnet = {
            subnet_name = local.subnet_name
          }
        }
      }
    }
  }

  lifecycle {
    ignore_changes = [labels]
  }
}

resource "null_resource" "validation-wait-gcp" {
  count = tobool(var.gcp_ce_site) ? 1 : 0
  provisioner "local-exec" {
    command = "sleep 70"
  }
}

resource "f5xc_tf_params_action" "apply_gcp_vpc" {
  count           = tobool(var.gcp_ce_site) ? 1 : 0
  depends_on      = [null_resource.validation-wait-gcp]
  namespace       = f5xc_gcp_vpc_site.site[0].namespace
  view_name       = f5xc_gcp_vpc_site.site[0].name
  view_kind       = "gcp_vpc_site"
  action          = ["APPLY"]
  wait_for_action = true
}

resource "null_resource" "check_site_status_cert" {
  count = tobool(var.gcp_ce_site) ? 1 : 0
  provisioner "local-exec" {
    command = format("bash ${path.module}/check_ce_status.sh config/namespaces/system/sites/%s api.p12 %s 3600 cert $VES_P12_PASSWORD", var.site_name, var.xc_tenant)
  }
}
