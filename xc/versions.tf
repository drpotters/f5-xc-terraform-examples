terraform {
  required_version = ">= 1.4.0"

  required_providers {
    f5xc = {
      source  = "F5Networks/f5xc"
      version = ">= 1.0.0"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">=3.18.0"
    }
    google = {
      source = "hashicorp/google"
    }
    kubernetes = {
      source = "hashicorp/kubernetes"
    }
    local = {
      source = "hashicorp/local"
    }
    null = {
      source = "hashicorp/null"
    }
    random = {
      source = "hashicorp/random"
    }
    tfe = {
      source = "hashicorp/tfe"
    }
    time = {
      source = "hashicorp/time"
    }
  }
}
