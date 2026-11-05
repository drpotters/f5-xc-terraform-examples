provider "f5xc" {
  api_url   = var.f5xc_api_url
  api_token = var.f5xc_api_token
}

provider "aws" {
  region      = var.aws_region
  access_key  = var.aws_access_key
  secret_key  = var.aws_secret_key
}
