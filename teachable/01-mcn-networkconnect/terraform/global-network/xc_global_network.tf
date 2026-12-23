resource "f5xc_virtual_network" "global_vn" {
  name      = format("%s-gn", local.workload_name)
  namespace = "system"

  network_choice = {
    global_network = true
  }
}
