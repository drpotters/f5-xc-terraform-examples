# ---------------------------------------------------------------------------- #
# Create XC WAAP WAF config
# ---------------------------------------------------------------------------- #

resource "f5xc_app_firewall" "waap-tf" {
  name        = format("%s-xcw-%s", local.project_prefix, local.build_suffix)
  description = format("WAF in block mode for %s", "${local.project_prefix}-xcw-${local.build_suffix}")
  namespace   = var.xc_namespace
  depends_on  = [f5xc_namespace.this]

  allowed_response_codes_choice = {
    allow_all_response_codes = true
  }

  anonymization_setting_choice = {
    default_anonymization = true
  }

  blocking_page_choice = {
    use_default_blocking_page = true
  }

  detection_setting_choice = {
    default_detection_settings = true
  }

  enforcement_mode_choice = jsondecode(
    tobool(var.xc_waf_blocking) ? jsonencode({ blocking = true }) : jsonencode({ monitoring = true })
  )
}
