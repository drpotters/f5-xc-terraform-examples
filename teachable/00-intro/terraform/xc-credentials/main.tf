provider "f5xc" {
  api_p12_file = var.xc_api_p12_file
  url          = var.xc_api_url
}

data "f5xc_namespace" "this" {
  name = "default"
}
