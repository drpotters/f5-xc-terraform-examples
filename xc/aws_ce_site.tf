resource "f5xc_cloud_credentials" "aws_cred" {
  count     = tobool(var.aws_ce_site) ? 1 : 0
  name      = format("%s-aws-creds-%s", local.project_prefix, local.build_suffix)
  namespace = "system"

  cloud_choice = {
    aws_secret_key = {
      access_key = var.aws_access_key
      secret_key = {
        secret_info_choice = {
          clear_secret_info = {
            url = "string:///${base64encode(var.aws_secret_key)}"
          }
        }
      }
    }
  }
}

resource "f5xc_aws_vpc_site" "aws_site" {
  count         = tobool(var.aws_ce_site) ? 1 : 0
  name          = coalesce(var.site_name, local.project_prefix)
  namespace     = "system"
  aws_region    = local.aws_region
  instance_type = "t3.xlarge"
  ssh_key       = var.ssh_key

  deployment_choice = {
    aws_cred = {
      name      = f5xc_cloud_credentials.aws_cred[0].name
      namespace = "system"
    }
  }

  vpc = {
    choice = {
      vpc_id = local.vpc_id
    }
  }

  site_type_choice = {
    ingress_gw = {
      aws_certified_hw = "aws-byol-voltmesh"
      az_nodes = [
        {
          aws_az_name = local.aws_ec2_azs
          local_subnet = {
            choice = {
              existing_subnet_id = local.aws_ec2_subnet
            }
          }
        }
      ]
    }
  }

  logs_receiver_choice = {
    logs_streaming_disabled = true
  }

  worker_nodes_choice = {
    no_worker_nodes = true
  }
}

resource "null_resource" "validation-wait-aws-ce" {
  count = tobool(var.aws_ce_site) ? 1 : 0
  provisioner "local-exec" {
    command = "sleep 70"
  }
}

resource "f5xc_tf_params_action" "example" {
  count           = tobool(var.aws_ce_site) ? 1 : 0
  depends_on      = [null_resource.validation-wait-aws-ce]
  namespace       = f5xc_aws_vpc_site.aws_site[0].namespace
  view_name       = f5xc_aws_vpc_site.aws_site[0].name
  view_kind       = "aws_vpc_site"
  action          = ["APPLY"]
  wait_for_action = true
}
