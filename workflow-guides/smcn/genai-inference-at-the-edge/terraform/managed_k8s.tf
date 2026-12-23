resource "f5xc_k8s_cluster" "mk8s" {
  name      = format("%s-mk8s", var.project_prefix)
  namespace = "system"

  apps_choice = {
    no_cluster_wide_apps = true
  }

  cluster_role_bindings_choice = {
    use_default_cluster_role_bindings = true
  }

  cluster_role_choice = {
    use_default_cluster_roles = true
  }

  pod_security_admission_choice = {
    use_default_pod_security_admission = true
  }

  global_access_choice = {
    global_access_enable = true
  }

  local_access_choice = {
    local_access_config = {
      local_domain = "kubernetes.default.svc"
    }
  }
}

resource "f5xc_cloud_credentials" "aws" {
  name        = format("%s-cred", var.project_prefix)
  description = format("AWS credentials which will be used to create site for %s", var.project_prefix)
  namespace   = "system"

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

resource "f5xc_aws_vpc_site" "this" {
  name          = format("%s-appstack", var.project_prefix)
  namespace     = "system"
  aws_region    = var.aws_region
  ssh_key       = var.ssh_key
  disk_size     = 80
  instance_type = "t3.xlarge"

  deployment_choice = {
    aws_cred = {
      name      = f5xc_cloud_credentials.aws.name
      namespace = "system"
    }
  }

  vpc = {
    choice = {
      new_vpc = {
        name_choice = {
          name_tag = format("%s-vpc", var.project_prefix)
        }
        primary_ipv4 = var.primary_ipv4
      }
    }
  }

  site_type_choice = {
    voltstack_cluster = {
      aws_certified_hw = "aws-byol-voltstack-combo"
      az_nodes = [
        {
          aws_az_name = format("%sa", var.aws_region)
          local_subnet = {
            choice = {
              subnet_param = {
                ipv4 = var.subnet_ipv4
              }
            }
          }
        }
      ]
      k8s_cluster_choice = {
        k8s_cluster = {
          name      = f5xc_k8s_cluster.mk8s.name
          namespace = "system"
        }
      }
    }
  }
}

resource "null_resource" "wait_for_aws_mns" {
  triggers = {
    depends = f5xc_aws_vpc_site.this.uid
  }
}

resource "f5xc_tf_params_action" "apply_aws_vpc" {
  depends_on      = [null_resource.wait_for_aws_mns]
  namespace       = f5xc_aws_vpc_site.this.namespace
  view_name       = f5xc_aws_vpc_site.this.name
  view_kind       = "aws_vpc_site"
  action          = ["APPLY"]
  wait_for_action = true
}
