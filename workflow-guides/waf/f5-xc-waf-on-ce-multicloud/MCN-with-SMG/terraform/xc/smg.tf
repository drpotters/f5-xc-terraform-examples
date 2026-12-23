resource "f5xc_known_label_key" "known_label_key" {
  key         = "mcn_smg_label"
  namespace   = "shared"
  description = "mcn smg key"
}

resource "f5xc_known_label" "known_label" {
  key         = f5xc_known_label_key.known_label_key.key
  value       = format("%s-label_value", local.project_prefix)
  namespace   = "shared"
  description = "mcn smg value"
  depends_on  = [f5xc_known_label_key.known_label_key]
}

# Create a virtual site that will identify services deployed in Azure, and GCP.
resource "f5xc_virtual_site" "site" {
  depends_on  = [f5xc_known_label.known_label]
  name        = format("%s-vsite", local.project_prefix)
  namespace   = "shared"
  description = format("Virtual site for %s", local.project_prefix)
  site_type   = ["CUSTOMER_EDGE"]

  site_selector = {
    expressions = [
      join(",", [for k, v in local.commonLabels : format("%s = %s", k, v)])
    ]
  }
}

# Create global network to connect the sites using a site mesh group
resource "f5xc_virtual_network" "global_vn" {
  name      = format("%s-gn", local.project_prefix)
  namespace = "system"

  network_choice = {
    global_network = true
  }
}

# Create full site mesh group with a label selector that each CE Site will be labeled on creation
resource "f5xc_site_mesh_group" "smg" {
  name      = format("%s-smg", local.project_prefix)
  namespace = "system"

  virtual_site = [
    {
      name      = f5xc_virtual_site.site.name
      namespace = "shared"
    }
  ]

  mesh_choice = {
    full_mesh = {
      full_mesh_choice = {
        control_and_data_plane_mesh = true
      }
    }
  }

  bfd_choice = {
    bfd_disabled = true
  }

  depends_on = [f5xc_virtual_site.site]
}
