# create namespace
resource "f5xc_namespace" "this" {
  count = var.vk8s ? 1 : 0
  name  = var.xc_namespace

  provisioner "local-exec" {
    command = "sleep 20s"
  }
}

/*
# create virtual site
resource "f5xc_virtual_site" "this" {
  count      = var.vk8s ? 1 : 0
  name       = "bot-defense-testing-virtual-site"
  namespace  = var.xc_namespace
  depends_on = [f5xc_namespace.this]
  site_selector = {
    expressions = [format("ves.io/siteName == %s", var.site_name)]
  }
  site_type = ["REGIONAL_EDGE"]
}
*/

# create vK8s
resource "f5xc_virtual_k8s" "this" {
  count      = var.vk8s ? 1 : 0
  name       = "${local.project_prefix}-${local.build_suffix}-vk8s"
  namespace  = var.xc_namespace
  depends_on = [f5xc_namespace.this]

  vsite_refs = [
    {
      name      = "ves-io-all-res"
      namespace = "shared"
    }
  ]

  provisioner "local-exec" {
    command = "sleep 100s"
  }

  provisioner "local-exec" {
    when    = destroy
    command = "sleep 20s"
  }
}

# Fetch kubeconfig via F5 XC API (f5xc_api_credential v1.0.0 no longer exposes .data)
resource "null_resource" "fetch_vk8s_kubeconfig" {
  count      = var.vk8s ? 1 : 0
  depends_on = [f5xc_virtual_k8s.this]

  triggers = {
    vk8s_uid = f5xc_virtual_k8s.this[0].uid
  }

  provisioner "local-exec" {
    command = <<-EOT
      mkdir -p "${path.root}/_output" && \
      curl -sf -X POST \
        --cert-type P12 \
        --cert "$${F5XCProvider_API_P12_FILE}:$${VES_P12_PASSWORD}" \
        -H 'Content-Type: application/json' \
        -d '{"name":"${substr(f5xc_virtual_k8s.this[0].uid, 1, 30)}","namespace":"system","type":"KUBE_CONFIG","expiration_days":20,"virtual_k8s_namespace":"${var.xc_namespace}","virtual_k8s_name":"${f5xc_virtual_k8s.this[0].name}"}' \
        "${var.api_url}/web/namespaces/system/api_credentials" \
      | jq -r '.data' | base64 -d > "${path.root}/_output/xc_vk8s_kubeconfig"
    EOT
  }
}

resource "local_file" "airline_manifest" {
  count    = var.vk8s ? 1 : 0
  source   = format("%s/airflask.yaml", path.module)
  filename = format("%s/_output/air-flask.yaml", path.root)
}

resource "time_sleep" "wait_k8s_server" {
  count           = var.vk8s ? 1 : 0
  depends_on      = [null_resource.fetch_vk8s_kubeconfig]
  create_duration = "120s"
}

# Deploy application
resource "null_resource" "apply_manifest" {
  count      = var.vk8s ? 1 : 0
  depends_on = [time_sleep.wait_k8s_server, null_resource.fetch_vk8s_kubeconfig]

  # download kubectl
  provisioner "local-exec" {
    command = "curl -LO https://storage.googleapis.com/kubernetes-release/release/$(curl -s https://storage.googleapis.com/kubernetes-release/release/stable.txt)/bin/linux/amd64/kubectl && chmod +x kubectl"
  }

  provisioner "local-exec" {
    command = "./kubectl apply -f _output/air-flask.yaml"
    environment = {
      KUBECONFIG = format("%s/_output/xc_vk8s_kubeconfig", path.root)
    }
  }

  provisioner "local-exec" {
    when    = destroy
    command = "./kubectl delete -f _output/air-flask.yaml --ignore-not-found=true"
    environment = {
      KUBECONFIG = format("%s/_output/xc_vk8s_kubeconfig", path.root)
    }
    on_failure = continue
  }
}
