resource "f5xc_app_type" "app-type" {
  count     = length(coalesce(var.xc_app_type, [])) != 0 ? 1 : 0
  name      = format("%s-app-type-%s", local.project_prefix, local.build_suffix)
  namespace = "shared"

  features = [
    {
      type = ["USER_BEHAVIOR_ANALYSIS"]
    }
  ]

  business_logic_markup_setting = {
    learn_from_redirect_traffic_choice = {
      enable = true
    }
  }
}
