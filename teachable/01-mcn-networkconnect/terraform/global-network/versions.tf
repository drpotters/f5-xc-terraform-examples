terraform {
  required_version = ">= 1.4.0"

  required_providers {
    tls = {
      source  = "hashicorp/tls"
      version = ">=4.1.0"
    }
    local = {
      source  = "hashicorp/local"
      version = ">=2.5.3"
    }
    random = {
      source  = "hashicorp/random"
      version = ">=3.5.0"
    }
    aws = {
      source  = "hashicorp/aws"
      version = ">=6.9.0"
    }
    f5xc = {
      source  = "F5Networks/f5xc"
      version = ">= 1.0.0"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">=4.40.0"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = ">=3.5.0"
    }
  }
}
