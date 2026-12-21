terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.12"
    }
  }
}

# The subscription comes from ARM_SUBSCRIPTION_ID, which ./lab sets for you.
provider "azurerm" {
  features {}
}
