# Destroy-time site decommission hooks (replaces removed volterra_site_state resource)
resource "terraform_data" "site_decommission_eks" {
  count = tobool(var.eks_ce_site) ? 1 : 0

  input = {
    api_url   = var.api_url
    site_name = var.site_name
  }

  provisioner "local-exec" {
    when       = destroy
    on_failure = continue
    command    = "curl -sf -X POST --cert-type P12 --cert \"$${F5XCProvider_API_P12_FILE}:$${VES_P12_PASSWORD}\" -H 'Content-Type: application/json' -d '{\"state\":\"DECOMMISSIONING\"}' \"${self.input.api_url}/config/namespaces/system/sites/${self.input.site_name}/state\""
  }
}

resource "terraform_data" "site_decommission_gke" {
  count = tobool(var.gke_ce_site) ? 1 : 0

  input = {
    api_url   = var.api_url
    site_name = var.gke_site_name
  }

  provisioner "local-exec" {
    when       = destroy
    on_failure = continue
    command    = "curl -sf -X POST --cert-type P12 --cert \"$${F5XCProvider_API_P12_FILE}:$${VES_P12_PASSWORD}\" -H 'Content-Type: application/json' -d '{\"state\":\"DECOMMISSIONING\"}' \"${self.input.api_url}/config/namespaces/system/sites/${self.input.site_name}/state\""
  }
}

resource "f5xc_registration_approval" "k8s-ce" {
  count        = tobool(var.eks_ce_site) ? 1 : 0
  depends_on   = [terraform_data.site_decommission_eks]
  namespace    = "system"
  cluster_name = var.site_name
  cluster_size = 1
  retry        = 5
  wait_time    = 60
  hostname     = "vp-manager-0"

  provisioner "local-exec" {
    command = "sleep 30"
  }
}

resource "f5xc_registration_approval" "gcp-ce" {
  count        = tobool(var.gke_ce_site) ? 1 : 0
  depends_on   = [terraform_data.site_decommission_gke]
  namespace    = "system"
  cluster_name = var.gke_site_name
  cluster_size = 1
  retry        = 5
  wait_time    = 60
  hostname     = "vp-manager-0"

  provisioner "local-exec" {
    command = "sleep 30"
  }
}
