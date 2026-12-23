terraform {
  required_version = ">= 1.4.0"

  required_providers {
    f5xc = {
      source  = "F5Networks/f5xc"
      version = ">= 1.0.0"
    }

    google = {
      source  = "hashicorp/google"
      version = "4.27.0"
    }

    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">=3.18.0"
    }
  }
}
