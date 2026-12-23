terraform {
  required_version = ">= 1.4.0"

  required_providers {
    f5xc = {
      source  = "F5Networks/f5xc"
      version = ">= 1.0.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.16.1"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">=3.76.0"
    }
  }
}
