resource "f5xc_namespace" "xc" {
  count = (local.create_xc_namespace) ? 1 : 0

  name = local.namespace
}
