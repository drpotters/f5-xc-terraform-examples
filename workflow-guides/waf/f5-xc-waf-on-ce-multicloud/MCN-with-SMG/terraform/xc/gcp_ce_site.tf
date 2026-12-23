resource "f5xc_cloud_credentials" "gcp_cred" {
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
  name          = local.gcp_site_name
  namespace     = "system"
  labels        = local.commonLabels
  ssh_key       = var.ssh_key
  gcp_region    = local.gcp_region
  instance_type = var.gcp_instance_type

  deployment_choice = {
    cloud_credentials = {
      name      = f5xc_cloud_credentials.gcp_cred.name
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
            name = local.gcp_vpc_name
          }
        }
      }
      local_subnet = {
        choice = {
          existing_subnet = {
            subnet_name = local.gcp_vpc_subnet
          }
        }
      }
    }
  }
}

resource "null_resource" "validation-wait-gcp" {
  depends_on = [f5xc_gcp_vpc_site.site, f5xc_site_mesh_group.smg]
  provisioner "local-exec" {
    command = "sleep 70"
  }
}

resource "f5xc_tf_params_action" "apply_gcp_vpc" {
  depends_on      = [null_resource.validation-wait-gcp]
  namespace       = f5xc_gcp_vpc_site.site.namespace
  view_name       = f5xc_gcp_vpc_site.site.name
  view_kind       = "gcp_vpc_site"
  action          = ["APPLY"]
  wait_for_action = true
}
