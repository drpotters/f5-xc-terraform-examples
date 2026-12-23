locals {
  cred_name             = ("" != var.prefix) ? format("%s-%s", var.prefix, var.name) : var.name
  create_creds          = ("" == var.azure_cloud_credentials_name)
  create_sa             = local.create_creds && var.azure_create_sa
  azure_subscription_id = try(coalesce(var.xc_azure_subscription_id, var.azure_subscription_id), null)
  azure_tenant_id       = try(coalesce(var.xc_azure_tenant_id, var.azure_tenant_id), null)
  azure_client_id       = local.create_sa ? azuread_application.this[0].client_id : try(coalesce(var.xc_azure_client_id, var.azure_client_id), null)
  azure_client_secret   = local.create_sa ? azuread_application_password.this[0].value : try(coalesce(var.xc_azure_client_secret, var.azure_client_secret), null)
}

resource "azuread_application" "this" {
  count        = local.create_sa ? 1 : 0
  display_name = local.cred_name
}

resource "azuread_service_principal" "this" {
  count     = local.create_sa ? 1 : 0
  client_id = azuread_application.this[0].client_id
}

resource "azuread_application_password" "this" {
  count          = local.create_sa ? 1 : 0
  application_id = azuread_application.this[0].id
}

resource "azurerm_role_assignment" "this" {
  count                = local.create_sa ? 1 : 0
  scope                = "/subscriptions/${local.azure_subscription_id}"
  role_definition_name = "Contributor"
  principal_id         = azuread_service_principal.this[0].object_id
}

resource "time_sleep" "wait_for_sp" {
  count           = local.create_sa ? 1 : 0
  create_duration = "30s"

  depends_on = [
    azurerm_role_assignment.this,
    azuread_application_password.this,
  ]
}

resource "f5xc_cloud_credentials" "this" {
  count     = local.create_creds ? 1 : 0
  name      = local.cred_name
  namespace = "system"

  cloud_choice = {
    azure_client_secret = {
      client_id = local.azure_client_id
      client_secret = {
        secret_info_choice = {
          clear_secret_info = {
            url = format("string:///%s", base64encode(local.azure_client_secret))
          }
        }
      }
      subscription_id = local.azure_subscription_id
      tenant_id       = local.azure_tenant_id
    }
  }

  depends_on = [time_sleep.wait_for_sp]
}
