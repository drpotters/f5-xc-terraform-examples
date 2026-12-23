terraform {
  required_version = ">= 1.4.0"

  required_providers {
    f5xc = {
      source  = "F5Networks/f5xc"
      version = ">= 1.0.0"
    }
  }
}

provider "f5xc" {
  api_p12_file = var.xc_api_p12_file
  url          = var.xc_api_url
}
