terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.56.1"
    }    
    f5xc = {
      source  = "F5Networks/f5xc"
      version = ">= 1.0.0"
    }
  }
}
