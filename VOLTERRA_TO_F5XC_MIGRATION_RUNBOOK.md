# Migration Runbook: `volterraedge/volterra` → `F5Networks/f5xc` (`v1.0.0`)

**Repository:** `f5-xc-terraform-examples`
**Target Provider:** `F5Networks/f5xc` (`>= 1.0.0`)
**Status:** Ready for review and phased execution

---

## 1. Executive Summary & Repository Inventory

A full scan of `f5-xc-terraform-examples` (excluding `.terraform/` and `*.tfstate*`) found:

| Category | Count | Scope |
| --- | ---: | --- |
| Terraform directories with `volterraedge/volterra` / `provider "volterra"` | **15** | See Section 1.1 |
| Legacy `resource "volterra_*"` declarations | **74** | 29 unique resource types |
| Legacy `data "volterra_*"` declarations | **1** | `data "volterra_namespace"` (`teachable/00-intro/terraform/xc-credentials/main.tf`) |
| External `f5devcentral/*/xc` modules wrapping `volterraedge/volterra` | **3** | `f5/xc/{aws-cloud-credentials,azure-cloud-credentials,aws-vpc-site}` |
| Legacy-syntax `f5xc_securemesh_site_v2` files (pre-`v1.0.0` TPF) | **4** | `f5/xc/securemesh2/volterra_provider/{aws,azure,gcp,oci}/*_verify_smv2.tf` |
| Tracked lockfiles referencing `volterraedge/volterra` | **1** | `f5/xc/aws-vpc-site/.terraform.lock.hcl` |
| GitHub Actions workflows setting `VOLT_API_URL` / `VOLT_API_P12_FILE` | **14** | `.github/workflows/*.yaml` |
| Documentation files referencing `VOLT_API_P12_FILE` | **14** | `README.md` + 13 `workflow-guides/**/*.{rst,md}` |

### 1.1 Terraform Directories Using `volterraedge/volterra`

| # | Directory | `versions.tf` / `providers` | Resources / Data Sources / Modules |
| --- | --- | --- | --- |
| 1 | `azure/networking/` | `versions.tf` | Unused `volterra` requirement; calls `f5devcentral/azure-vnet-site-networking/xc` (`v0.0.4`, pure Azure) |
| 2 | `f5/xc/aws-cloud-credentials/` | `versions.tf`, `main.tf` | Calls `f5devcentral/aws-cloud-credentials/xc` (`v0.0.4`) |
| 3 | `f5/xc/aws-vpc-site/` | `versions.tf`, `main.tf`, `.terraform.lock.hcl` | Calls `f5devcentral/aws-vpc-site/xc` (`v0.0.17`) |
| 4 | `f5/xc/azure-cloud-credentials/` | `versions.tf`, `main.tf` | Calls `f5devcentral/azure-cloud-credentials/xc` (`v0.0.7`) |
| 5 | `teachable/00-intro/terraform/xc-credentials/` | `versions.tf`, `main.tf`, `outputs.tf` | `data "volterra_namespace"` |
| 6 | `teachable/01-mcn-networkconnect/terraform/enhanced-firewall/` | `versions.tf`, `main.tf`, `outputs.tf` | `volterra_enhanced_firewall_policy` |
| 7 | `teachable/01-mcn-networkconnect/terraform/global-network/` | `versions.tf`, `main.tf`, `outputs.tf` | `volterra_virtual_network`, `volterra_origin_pool`, `volterra_tcp_loadbalancer` |
| 8 | `telemetry/f5-xc-telemetry-elk/logs/xc_glr/` | `provider.tf` | `volterra_global_log_receiver` |
| 9 | `workflow-guides/smcn/app-delivery-fabric/terraform/workload/` | `versions.tf`, `main.tf`, `locals.tf`, `outputs.tf` | `volterra_namespace`, `2× volterra_origin_pool`, `2× volterra_http_loadbalancer` |
| 10 | `workflow-guides/smcn/genai-inference-at-the-edge/terraform/` | `versions.tf`, `main.tf`, `outputs.tf` | `volterra_k8s_cluster`, `volterra_cloud_credentials`, `volterra_aws_vpc_site`, `volterra_tf_params_action`, `volterra_origin_pool`, `volterra_app_firewall`, `volterra_http_loadbalancer` |
| 11 | `workflow-guides/smcn/mcn-distributed-apps-l3/terraform/gcp-site/` | `main.tf`, `locals.tf` | `volterra_cloud_credentials`, `volterra_gcp_vpc_site`, `volterra_cloud_site_labels`, `volterra_tf_params_action` *(Note: `terraform-google-volterra//modules/region-locations` only maps GCP regions to lat/long)* |
| 12 | `workflow-guides/smcn/mcn-distributed-apps-l3/terraform/xc-config/` | `main.tf`, `outputs.tf` | `volterra_enhanced_firewall_policy`, `volterra_virtual_site`, `volterra_virtual_network`, `volterra_site_mesh_group` |
| 13 | `workflow-guides/smcn/mcn-distributed-apps-l3/terraform/workload/` | `versions.tf`, `main.tf`, `outputs.tf` | `volterra_namespace`, `volterra_healthcheck`, `2× volterra_origin_pool`, `volterra_app_type`, `volterra_http_loadbalancer` |
| 14 | `workflow-guides/waf/f5-xc-waf-on-ce-multicloud/MCN-with-SMG/terraform/xc/` | `versions.tf`, `main.tf`, `locals.tf`, `productpage.tf` | `volterra_known_label_key`, `volterra_known_label`, `volterra_virtual_site`, `volterra_virtual_network`, `volterra_site_mesh_group`, `2× volterra_cloud_credentials`, `volterra_azure_vnet_site`, `volterra_gcp_vpc_site`, `2× volterra_cloud_site_labels`, `2× volterra_tf_params_action`, `volterra_app_firewall`, `2× volterra_origin_pool`, `2× volterra_http_loadbalancer` |
| 15 | `xc/` | `versions.tf`, `main.tf`, `outputs.tf` | `volterra_namespace`, `volterra_virtual_site` (commented), `volterra_virtual_k8s`, `volterra_api_credential`, `3× volterra_cloud_credentials`, `volterra_aws_vpc_site`, `volterra_azure_vnet_site`, `volterra_gcp_vpc_site`, `3× volterra_tf_params_action`, `2× volterra_site_state`, `2× volterra_registration_approval`, `volterra_discovery`, `volterra_api_definition`, `volterra_app_type`, `volterra_app_setting`, `volterra_malicious_user_mitigation`, `volterra_app_firewall`, `volterra_origin_pool`, `volterra_http_loadbalancer` |

### 1.2 Reference Implementations Already Migrated in Repo
Use these existing `F5Networks/f5xc` directories as canonical formatting and HCL pattern references:
- `f5/xc/azure-vnet-site/` (migrated in commit `4ebe58e`) — demonstrates inlining `f5devcentral/azure-vnet-site/xc`, `jsondecode(jsonencode(...))` for dynamic choice objects, `uid` outputs, and `f5xc_tf_params_action`.
- `f5/xc/securemesh2/aws/scale_test/` (`versions.tf` uses `F5Networks/f5xc >= 1.0.0`).

### 1.3 Non-Terraform `volterra` References (DO NOT CHANGE)
Do **not** alter runtime F5 XC platform identifiers, URLs, headers, or Kubernetes manifests:
- `*.console.ves.volterra.io/api`, `register.ves.volterra.io`, `register-tls.ves.volterra.io`
- `x-volterra-location` HTTP header references (`workflow-guides/smcn/application-dmz/README.md`)
- `.spec.volterra_software_version` API JSON field in `f5/xc/securemesh2/scripts/list_and_delete_sites.sh`
- `gcr.io/volterraio/vpm`, `gcr.io/volterraio/volterra-ce-init`, `volterra-sa` in `{aws/eks-cluster,gcp/gke-cluster}/ce-deployment/*.tf`
- `VES_P12_PASSWORD` environment variable (still used by `F5Networks/f5xc` `v1.0.0` for `.p12` certificate decryption)

---

## 2. Critical Breaking Changes & Design Decisions (`v1.0.0` TPF)

`F5Networks/f5xc` (`v1.0.0`) is built on the **Terraform Plugin Framework (TPF)** rather than SDKv2. Every phase below must account for these breaking differences:

1. **Provider Declaration & Environment Variables**
   - `source = "volterraedge/volterra"` → `source = "F5Networks/f5xc"`, `version = ">= 1.0.0"` (and `required_version = ">= 1.4.0"` or `">= 1.5.0"`).
   - `provider "volterra"` → `provider "f5xc"`.
   - Environment variables: `VOLT_API_URL` → `F5XCProvider_URL`, `VOLT_API_P12_FILE` → `F5XCProvider_API_P12_FILE` (`VES_P12_PASSWORD` stays unchanged).

2. **Nested Blocks → Object/List Attributes + Explicit `*_choice` Oneof Wrappers**
   - Nested configurations use attribute assignment (`attr = { ... }` / `attr = [ { ... } ]`) instead of HCL blocks (`attr { ... }`).
   - Mutually exclusive oneofs live inside explicit `*_choice` objects (e.g., `loadbalancer_type_choice`, `advertise_choice`, `waf_choice`, `tls_choice`, `cloud_choice`, `mesh_choice`, `health_check_choice`, `receiver_choice`, `network_choice`).
   - Single-select enum fields are now `List of String` (e.g., `loadbalancer_algorithm = ["LB_OVERRIDE"]`, `endpoint_selection = ["LOCAL_PREFERRED"]`, `site_type = ["CUSTOMER_EDGE"]`, `action = ["APPLY"]`, `type = ["USER_BEHAVIOR_ANALYSIS"]`).

3. **No `dynamic` Blocks on Plugin Framework Attributes**
   - `dynamic "..."` blocks fail validation on object/list attributes.
   - Replace with conditional expressions (`cond ? { ... } : null`), `concat(...)` for lists, or `jsondecode(cond ? jsonencode({ ... }) : jsonencode({ ... }))` when conditional branches return different choice arms (matching `f5/xc/azure-vnet-site/azure-vnet-site.tf`).

4. **`.id` → `.uid` and Output Attribute Changes**
   - TPF resources expose **`uid`** instead of `id` (see `f5/xc/azure-vnet-site/outputs.tf:7`). Update:
     - `teachable/01-mcn-networkconnect/terraform/global-network/outputs.tf` (`volterra_tcp_loadbalancer.azure_ssh_access.id` → `.uid` or verify `.host_name`)
     - `workflow-guides/smcn/genai-inference-at-the-edge/terraform/managed_k8s.tf` (`volterra_aws_vpc_site.this.id` → `.uid`)
     - `xc/xc_vk8s.tf` (`volterra_virtual_k8s.this.0.id` → `f5xc_virtual_k8s.this[0].uid`)
     - `f5/xc/aws-vpc-site/outputs.tf`, `f5/xc/aws-cloud-credentials/outputs.tf`, `f5/xc/azure-cloud-credentials/outputs.tf`
   - `f5xc_http_loadbalancer` exposes **`host_name`** (no `.cname` attribute) — update `xc/outputs.tf:14`.
   - `data.f5xc_namespace` does **not** expose `.tenant_name` — in `teachable/00-intro/terraform/xc-credentials/outputs.tf`, derive tenant from `var.xc_api_url` (e.g., regex on `https://<tenant>.console...`) or remove/update the output.

5. **Removed / Redesigned Resources Requiring Architectural Adjustments**
   - **`volterra_cloud_site_labels` (Removed in `f5xc` v1.0.0):**
     - Set `labels = { ... }` directly on `f5xc_aws_vpc_site`, `f5xc_azure_vnet_site`, or `f5xc_gcp_vpc_site` instead of creating a separate label resource. Adjust `lifecycle.ignore_changes` (remove `labels` from `ignore_changes` if Terraform manages those labels) and adjust `depends_on` ordering.
   - **`volterra_site_state` (Data Source only in `f5xc` v1.0.0 — no resource):**
     - `xc/ce_registration.tf` uses `resource "volterra_site_state"` as a destroy-time `DECOMMISSIONING` hook (`when = "delete"`). Remove the resource blocks and, if EKS/GKE CE decommission on `terraform destroy` is still needed, replace with a `terraform_data` / `null_resource` destroy-time `local-exec` calling the F5 XC `site_state` REST API.
   - **`f5xc_api_credential` (`.data` attribute removed in `f5xc` v1.0.0):**
     - `xc/xc_vk8s.tf` writes `_output/xc_vk8s_kubeconfig` from `base64decode(volterra_api_credential.this.0.data)`. In `v1.0.0`, `f5xc_api_credential` only exposes `credential_name` (and `spec` is deprecated). Replace kubeconfig retrieval with a `local-exec` / HTTP script calling `POST /api/web/namespaces/system/api_credentials` (or `vesctl`) to fetch and decode the kubeconfig before `apply_manifest` runs.
   - **Newly Required Fields on `f5xc_http_loadbalancer`:**
     - `api_discovery_choice` and `api_testing_choice` are **Required** in `v1.0.0` (set `{ disable_api_discovery = true }` and `{ disable_api_testing = true }` where disabled).
   - **Read-Only `tenant` in Nested References:**
     - `tenant` is Read-Only on site/pool/vsite references inside `f5xc_discovery`, `f5xc_origin_pool`, `f5xc_http_loadbalancer` (`site`, `pool`), `f5xc_site_mesh_group`, and `f5xc_virtual_k8s` (`vsite_refs`). Remove `tenant = ...` where Read-Only (keep `tenant` only on cross-namespace shared refs where schema explicitly marks it Optional, such as `f5xc_http_loadbalancer` `api_definition` or `app_firewall`).
   - **`f5xc_tf_params_action` Schema Change:**
     - `site_name` → `view_name`, `site_kind` → `view_kind`, add `namespace = "system"`, `action = ["APPLY"]`, remove `ignore_on_update`.

6. **External `f5devcentral/*/xc` Registry Modules**
   - `f5/xc/aws-cloud-credentials/`, `f5/xc/azure-cloud-credentials/`, and `f5/xc/aws-vpc-site/` call `f5devcentral/*/xc` registry modules that internally require `volterraedge/volterra`. Mirror `f5/xc/azure-vnet-site/` (commit `4ebe58e`) by inlining `f5xc_*` resources directly into each root module (or upgrade to `F5Networks/f5xc`-backed module releases when available).

---

## 3. Resource & Data Source Mapping Table

| Legacy (`volterraedge/volterra`) | Target (`F5Networks/f5xc` v1.0.0) | Key Schema Changes |
| --- | --- | --- |
| `data "volterra_namespace"` | `data "f5xc_namespace"` | No `.tenant_name` output attribute. |
| `volterra_namespace` | `f5xc_namespace` | Direct rename (`name`, `description`). |
| `volterra_known_label_key` | `f5xc_known_label_key` | Direct rename (`key`, `namespace`, `description`). |
| `volterra_known_label` | `f5xc_known_label` | Direct rename (`key`, `value`, `namespace`, `description`). |
| `volterra_cloud_credentials` | `f5xc_cloud_credentials` | `cloud_choice = { aws_secret_key \| azure_client_secret \| gcp_cred_file = { ... } }`; secrets use `secret_info_choice = { clear_secret_info = { url = ... } }`. |
| `volterra_aws_vpc_site` | `f5xc_aws_vpc_site` | `vpc.choice`, `site_type_choice`, `deployment_choice`, `worker_nodes_choice`, `logs_receiver_choice`, `blocked_services_choice`, `direct_connect_choice`, `internet_vip_choice`, `egress_gateway_choice`, `security_group_choice`, `routing_type_choice`; `.id` → `.uid`. |
| `volterra_azure_vnet_site` | `f5xc_azure_vnet_site` | Follow `f5/xc/azure-vnet-site/azure-vnet-site.tf` (`region_choice`, `vnet.choice`, `site_type_choice`, `deployment_choice`, `worker_nodes_choice`, `logs_receiver_choice`, `blocked_services_choice`). |
| `volterra_gcp_vpc_site` | `f5xc_gcp_vpc_site` | `site_type_choice`, `deployment_choice = { cloud_credentials = ... }`, `private_connectivity_choice`, `logs_receiver_choice`, `blocked_services_choice`, `offline_survivability_mode`. |
| `volterra_cloud_site_labels` | **Removed** | Move `labels = { ... }` onto `f5xc_*_site` directly. |
| `volterra_tf_params_action` | `f5xc_tf_params_action` | `namespace`, `view_kind`, `view_name`, `action = ["APPLY"]`, `wait_for_action`; drop `ignore_on_update`. |
| `volterra_registration_approval` | `f5xc_registration_approval` | Add `namespace = "system"`; `tunnel_type` (optional) is `List of String`. |
| `volterra_site_state` (resource) | **Removed (Data Source only)** | Remove resource; replace delete hook with REST API call if required. |
| `volterra_virtual_site` | `f5xc_virtual_site` | `site_type = ["CUSTOMER_EDGE"]`, `site_selector = { expressions = [...] }`. |
| `volterra_virtual_network` | `f5xc_virtual_network` | `network_choice = { global_network = true }` (arms `global_network`, `site_local_network`, `site_local_inside_network` are mutually exclusive). |
| `volterra_site_mesh_group` | `f5xc_site_mesh_group` | `virtual_site = [{ ... }]`, `mesh_choice = { full_mesh = { full_mesh_choice = { control_and_data_plane_mesh = true } } }`, `bfd_choice`, `re_fallback_choice`. |
| `volterra_enhanced_firewall_policy` | `f5xc_enhanced_firewall_policy` | `rule_choice = { rule_list = { rules = [...] } }`. |
| `volterra_discovery` | `f5xc_discovery` | `where.ref_or_selector_choice.site` (`ref = [...]`, `network_type = [...]`), `discovery_choice.discovery_k8s`, `cluster_identifier_choice`. |
| `volterra_healthcheck` | `f5xc_healthcheck` | `health_check_choice = { http_health_check = { host_header_choice = { ... }, ... } }`, `jitter_choice`. |
| `volterra_origin_pool` | `f5xc_origin_pool` | `loadbalancer_algorithm = [...]`, `endpoint_selection = [...]`, `port_choice`, `origin_servers = [{ choice = { ... } }]`, `tls_choice`, `upstream_conn_pool_reuse_type`, `healthcheck = [{ ... }]`. |
| `volterra_http_loadbalancer` | `f5xc_http_loadbalancer` | Required: `api_discovery_choice`, `api_testing_choice`, `domains`, `loadbalancer_type_choice`. Convert `advertise_choice`, `default_route_pools`, `routes`, `waf_choice`, `hash_policy_choice`, `service_policy_choice`, `user_id_choice`, `rate_limit_choice`, `malicious_user_detection_choice`, `challenge_type_choice`, `bot_defense_choice`, `api_definition_choice`, `sensitive_data_policy_choice`, `threat_mesh_choice`, `malware_protection_choice`, `trust_client_ip_headers_choice`; `.cname` → `.host_name`. |
| `volterra_tcp_loadbalancer` | `f5xc_tcp_loadbalancer` | `loadbalancer_type_choice = { tcp = true }`, `port_choice`, `sni_default_lb_choice`, `advertise_choice`, `hash_policy_choice`, `cluster_retract_choice`, `service_policy_choice`, `origin_pools_weights`; `.id` → `.uid`. |
| `volterra_app_firewall` | `f5xc_app_firewall` | `enforcement_mode_choice`, `detection_setting_choice`, `allowed_response_codes_choice`, `anonymization_setting_choice`, `blocking_page_choice`. |
| `volterra_app_type` | `f5xc_app_type` | `features = [{ type = ["USER_BEHAVIOR_ANALYSIS"] }]`, `business_logic_markup_setting.learn_from_redirect_traffic_choice`. |
| `volterra_app_setting` | `f5xc_app_setting` | `app_type_settings = [{ app_type_ref = [...], business_logic_markup_setting = ..., user_behavior_analysis_setting = ... }]`. |
| `volterra_malicious_user_mitigation` | `f5xc_malicious_user_mitigation` | `mitigation_type.rules` with `threat_level.threat_level_choice` and `mitigation_action.mitigation_action_choice`. |
| `volterra_api_definition` | `f5xc_api_definition` | Direct rename (`swagger_specs`). |
| `volterra_k8s_cluster` | `f5xc_k8s_cluster` | `local_access_choice`, `global_access_choice`, `cluster_role_choice`, `cluster_role_bindings_choice`, `pod_security_admission_choice`, `pod_security_policy_choice`, `apps_choice`, `insecure_registries_choice`, `cluster_scoped_resource_access_choice`, `vk8s_namespace_access_choice`. |
| `volterra_virtual_k8s` | `f5xc_virtual_k8s` | `vsite_refs = [{ name = ..., namespace = ... }]` (`tenant` is Read-Only); `.id` → `.uid`. |
| `volterra_api_credential` | `f5xc_api_credential` | No `.data` attribute in `v1.0.0` (fetch kubeconfig via API/script). |
| `volterra_global_log_receiver` | `f5xc_global_log_receiver` | `filter_choice`, `log_type_choice`, `receiver_choice.http_receiver`. |

---

## 4. Phased Execution Runbook

### Phase 0: Branch Setup & State Strategy
- [ ] Create migration branch:
  ```bash
  git checkout -b feat/migrate-volterra-to-f5xc
  ```
- [ ] Verify Terraform CLI >= 1.5.0 (`terraform version`).
- [ ] Choose state migration approach per environment:
  - **Fresh deployments / CI demos:** Edit HCL, remove `.terraform.lock.hcl` if present, run `terraform init -upgrade`, `terraform validate`, `terraform plan`.
  - **Existing live Terraform states:** `terraform state replace-provider` will not map `volterra_*` resource types to `f5xc_*` or reshape nested block schemas. Remove old resources from state (`terraform state rm <addr>`) and add `import` blocks (`id = "<namespace>/<name>"`, `to = f5xc_<type>.<name>`), run `terraform plan` to verify no unintended replacement, apply imports, then remove the temporary `import` blocks.

---

### Phase 1: Standalone & Leaf Configurations

#### 1.1 `azure/networking/`
- [ ] Edit `azure/networking/versions.tf`: remove unused `volterra` entry from `required_providers` (the module `f5devcentral/azure-vnet-site-networking/xc` uses only `azurerm` and `azuread`).
- [ ] Validate:
  ```bash
  terraform -chdir=azure/networking init -upgrade -backend=false && terraform -chdir=azure/networking validate
  ```

#### 1.2 `teachable/00-intro/terraform/xc-credentials/`
- [ ] Edit `versions.tf`: set `required_version = ">= 1.4.0"` and replace `volterra` with `f5xc = { source = "F5Networks/f5xc", version = ">= 1.0.0" }`.
- [ ] Edit `main.tf`: change `provider "volterra"` → `provider "f5xc"` and `data "volterra_namespace" "this"` → `data "f5xc_namespace" "this"`.
- [ ] Edit `outputs.tf`: replace `data.volterra_namespace.this.tenant_name` (unsupported in `f5xc_namespace`) by parsing tenant from `var.xc_api_url` (e.g., `regex("^https://([^.]+)\\.", var.xc_api_url)[0]`).
- [ ] Validate:
  ```bash
  terraform -chdir=teachable/00-intro/terraform/xc-credentials init -upgrade -backend=false && terraform -chdir=teachable/00-intro/terraform/xc-credentials validate
  ```

#### 1.3 `telemetry/f5-xc-telemetry-elk/logs/xc_glr/`
- [ ] Edit `provider.tf`: set `required_version = ">= 1.4.0"`, replace `volterra` with `f5xc` (`F5Networks/f5xc`, `>= 1.0.0`), rename `provider "volterra"` → `provider "f5xc"`.
- [ ] Edit `glr.tf`: migrate `volterra_global_log_receiver.example` → `f5xc_global_log_receiver.example` using `filter_choice` (choose one of `ns_all`, `ns_current`, or `ns_list` via conditional), `log_type_choice = { audit_logs = true }`, and `receiver_choice = { http_receiver = { ... } }`.
- [ ] Validate:
  ```bash
  terraform -chdir=telemetry/f5-xc-telemetry-elk/logs/xc_glr init -upgrade -backend=false && terraform -chdir=telemetry/f5-xc-telemetry-elk/logs/xc_glr validate
  ```

#### 1.4 `teachable/01-mcn-networkconnect/terraform/enhanced-firewall/`
- [ ] Edit `versions.tf` and `main.tf`: switch `volterra` → `f5xc`.
- [ ] Edit `enhanced_firewall.tf`: migrate `volterra_enhanced_firewall_policy.aws_fw_rules` → `f5xc_enhanced_firewall_policy.aws_fw_rules` using `rule_choice = { rule_list = { rules = [...] } }`.
- [ ] Validate:
  ```bash
  terraform -chdir=teachable/01-mcn-networkconnect/terraform/enhanced-firewall init -upgrade -backend=false && terraform -chdir=teachable/01-mcn-networkconnect/terraform/enhanced-firewall validate
  ```

#### 1.5 `teachable/01-mcn-networkconnect/terraform/global-network/`
- [ ] Edit `versions.tf` and `main.tf`: switch `volterra` → `f5xc`.
- [ ] Edit `xc_global_network.tf`: migrate `volterra_virtual_network.global_vn` → `f5xc_virtual_network.global_vn` with `network_choice = { global_network = true }`.
- [ ] Edit `ssh_access.tf`: migrate `volterra_origin_pool.azure_ssh_access` → `f5xc_origin_pool.azure_ssh_access` and `volterra_tcp_loadbalancer.azure_ssh_access` → `f5xc_tcp_loadbalancer.azure_ssh_access`.
- [ ] Edit `outputs.tf`: update `volterra_virtual_network.global_vn.*` → `f5xc_virtual_network.global_vn.*`, and `volterra_tcp_loadbalancer.azure_ssh_access.id` → `f5xc_tcp_loadbalancer.azure_ssh_access.uid` (or `.host_name`).
- [ ] Validate:
  ```bash
  terraform -chdir=teachable/01-mcn-networkconnect/terraform/global-network init -upgrade -backend=false && terraform -chdir=teachable/01-mcn-networkconnect/terraform/global-network validate
  ```

#### 1.6 Cleanup Pre-`v1.0.0` Drafts in `f5/xc/securemesh2/volterra_provider/` *(Recommended)*
- [ ] Update `f5/xc/securemesh2/volterra_provider/{aws,azure,gcp,oci}/*_verify_smv2.tf` from SDKv2 block syntax to `F5Networks/f5xc` `v1.0.0` attribute syntax (`provider_choice`, `blocked_services_choice`, `logs_receiver_choice`, `tunnel_type = [...]`, `load_balancing.vip_vrrp_mode = [...]`, `software_settings.sw.volterra_sw_version_choice`) and add `versions.tf` / `provider "f5xc"`.

---

### Phase 2: External `f5devcentral/*/xc` Module Wrappers (`f5/xc/`)

Follow the inlining pattern from `f5/xc/azure-vnet-site/` (commit `4ebe58e`) so none of these directories depend on `volterraedge/volterra` transitively:

- [ ] **`f5/xc/aws-cloud-credentials/`**
  - Update `versions.tf` and `main.tf` (`volterra` → `f5xc`).
  - Replace `module "aws_cloud_credentials"` (`f5devcentral/aws-cloud-credentials/xc` `v0.0.4`) in `aws_cloud_credentials.tf` with direct `f5xc_cloud_credentials` (and optional AWS IAM user/access key resources if `var.aws_create_iam_user` is enabled).
  - Update `outputs.tf` to reference `f5xc_cloud_credentials` (`.name`, `.namespace`, `.uid`).
- [ ] **`f5/xc/azure-cloud-credentials/`**
  - Update `versions.tf` and `main.tf` (`volterra` → `f5xc`).
  - Replace `module "azure_cloud_credentials"` (`f5devcentral/azure-cloud-credentials/xc` `v0.0.7`) in `azure_cloud_credentials.tf` with direct `f5xc_cloud_credentials` (and optional `azuread_*` / `azurerm_*` resources if `var.azure_create_sa` is enabled).
  - Update `outputs.tf` to reference `f5xc_cloud_credentials` (`.name`, `.namespace`, `.uid`).
- [ ] **`f5/xc/aws-vpc-site/`**
  - Update `versions.tf` and `main.tf` (`volterra` → `f5xc`).
  - Inline `f5xc_aws_vpc_site` + `f5xc_tf_params_action` (and AWS VPC/subnet networking) in `aws-vpc-site.tf`, replacing `module "aws_vpc_site"` (`f5devcentral/aws-vpc-site/xc` `v0.0.17`). Move `labels` directly onto `f5xc_aws_vpc_site`.
  - Update `outputs.tf` (`id` → `.uid`, `apply_tf_output_map` parsed from `f5xc_tf_params_action.action_apply.tf_output`).
  - Remove `f5/xc/aws-vpc-site/.terraform.lock.hcl` and regenerate via `terraform init -upgrade`.
- [ ] Validate all three directories:
  ```bash
  for d in f5/xc/aws-cloud-credentials f5/xc/azure-cloud-credentials f5/xc/aws-vpc-site; do
    terraform -chdir="$d" init -upgrade -backend=false && terraform -chdir="$d" validate
  done
  ```

---

### Phase 3: Workflow Guides (`workflow-guides/`)

#### 3.1 `workflow-guides/smcn/app-delivery-fabric/terraform/workload/`
- [ ] Update `versions.tf`, `main.tf`, `locals.tf`, `outputs.tf` (`volterra` → `f5xc`).
- [ ] Convert `xc-namespace.tf` (`f5xc_namespace.xc`).
- [ ] Convert `xc-details-loadbalancer.tf` and `xc-product-loadbalancer.tf` (`f5xc_origin_pool`, `f5xc_http_loadbalancer` — include required `api_discovery_choice` and `api_testing_choice`).
- [ ] Validate with `terraform init -upgrade -backend=false && terraform validate`.

#### 3.2 `workflow-guides/smcn/genai-inference-at-the-edge/terraform/`
- [ ] Update `versions.tf`, `main.tf`, `outputs.tf` (`volterra` → `f5xc`).
- [ ] Convert `managed_k8s.tf`: `f5xc_k8s_cluster.mk8s`, `f5xc_cloud_credentials.aws`, `f5xc_aws_vpc_site.this`, `null_resource.wait_for_aws_mns` (`.id` → `.uid`), `f5xc_tf_params_action.apply_aws_vpc`.
- [ ] Convert `xc_loadbalancer.tf`: `f5xc_origin_pool.op` (remove Read-Only `tenant`), `f5xc_app_firewall.waap-tf`, `f5xc_http_loadbalancer.lb_https`.
- [ ] Validate with `terraform init -upgrade -backend=false && terraform validate`.

#### 3.3 `workflow-guides/smcn/mcn-distributed-apps-l3/terraform/`
- [ ] **`gcp-site/`**:
  - Update `main.tf` (`volterra` → `f5xc`).
  - Update `locals.tf` (`volterra_cloud_credentials.gcp` → `f5xc_cloud_credentials.gcp`).
  - Update `f5xcSite.tf`: `f5xc_cloud_credentials.gcp`, `f5xc_gcp_vpc_site.perimeter` (include `labels = local.tags`), remove `volterra_cloud_site_labels.labels`, and convert `f5xc_tf_params_action.perimeter`.
- [ ] **`xc-config/`**:
  - Update `main.tf` and `outputs.tf` (`volterra` → `f5xc`).
  - Update `xc_enhanced_firewall_policy.tf` (`f5xc_enhanced_firewall_policy.mcn_nc_efp`).
  - Update `xc_resources.tf`: `f5xc_virtual_site.site` (`site_type = ["CUSTOMER_EDGE"]`), `f5xc_virtual_network.global_vn` (`network_choice = { global_network = true }` — note `site_local_network` cannot be combined with `global_network` in `network_choice`), `f5xc_site_mesh_group.smg`.
- [ ] **`workload/`**:
  - Update `versions.tf`, `main.tf`, `outputs.tf` (`volterra` → `f5xc`).
  - Rewrite `xc_loadbalancer.tf`: convert `f5xc_namespace.this`, `f5xc_healthcheck.aws-hc`, `f5xc_origin_pool.{aws-op,azure-op}` (replace `dynamic "origin_servers"` with conditional list), `f5xc_app_type.app-type`, `f5xc_http_loadbalancer.lb_https` (replace all 7 `dynamic` blocks with `*_choice` / conditional expressions).
- [ ] Validate all three directories (`gcp-site`, `xc-config`, `workload`).

#### 3.4 `workflow-guides/waf/f5-xc-waf-on-ce-multicloud/MCN-with-SMG/terraform/xc/`
- [ ] Update `versions.tf`, `main.tf`, `locals.tf`, `productpage.tf` (`volterra` → `f5xc`).
- [ ] Convert `smg.tf`: `f5xc_known_label_key`, `f5xc_known_label`, `f5xc_virtual_site`, `f5xc_virtual_network`, `f5xc_site_mesh_group`.
- [ ] Convert `azure_ce_site.tf` and `gcp_ce_site.tf`: `f5xc_cloud_credentials`, `f5xc_azure_vnet_site`, `f5xc_gcp_vpc_site`, `f5xc_tf_params_action`; remove `volterra_cloud_site_labels.{labels,labels2}` and move `labels = local.commonLabels` directly onto both site resources.
- [ ] Convert `xc_waf.tf`, `xc_details-loadbalancer.tf`, `xc_product-loadbalancer.tf` (remove Read-Only `tenant` from `site_locator.site` and `advertise_custom`).
- [ ] Validate with `terraform init -upgrade -backend=false && terraform validate`.

---

### Phase 4: Core `xc/` Stack

- [ ] Edit `xc/versions.tf` and `xc/main.tf` (`volterra` → `f5xc`).
- [ ] Edit `xc/aws_ce_site.tf`, `xc/azure_ce_site.tf`, `xc/gcp_ce_site.tf` (`f5xc_cloud_credentials`, `f5xc_*_site`, `f5xc_tf_params_action`).
- [ ] Edit `xc/ce_registration.tf`:
  - Convert `volterra_registration_approval.{k8s-ce,gcp-ce}` → `f5xc_registration_approval` (add `namespace = "system"`).
  - Remove `resource "volterra_site_state"` (`site`, `site2`) and replace destroy-time decommission hook if EKS/GKE CE teardown is required.
- [ ] Edit `xc/service_discovery.tf` (`f5xc_discovery.svc-discovery`).
- [ ] Edit `xc/xc_apip.tf`, `xc/xc_app_type.tf`, `xc/xc_mud.tf`, `xc/xc_waf.tf`.
- [ ] Edit `xc/xc_vk8s.tf`:
  - Convert `f5xc_namespace.this`, `f5xc_virtual_k8s.this` (drop Read-Only `tenant` in `vsite_refs` if rejected by schema; use `.uid` instead of `.id`).
  - Replace `volterra_api_credential.this.0.data` kubeconfig extraction with an API/CLI step writing `_output/xc_vk8s_kubeconfig`.
- [ ] Rewrite `xc/xc_loadbalancer.tf`:
  - Convert `f5xc_origin_pool.op` (replace 4 `dynamic "origin_servers"` / nested `dynamic` blocks with `concat(...)` / conditional lists).
  - Convert `f5xc_http_loadbalancer.lb_https` (replace all `dynamic` blocks with `*_choice` attributes and `jsondecode(jsonencode(...))` where needed; add `api_testing_choice`; migrate `https_auto_cert` including `dns_volterra_managed` → `dns_choice`).
- [ ] Edit `xc/outputs.tf` (`f5xc_http_loadbalancer.lb_https.name`, `.host_name` replacing `.cname`, `f5xc_app_firewall.waap-tf.name`, `f5xc_tf_params_action.action_apply[0].tf_output`).
- [ ] Validate `xc/` with `terraform init -upgrade -backend=false && terraform validate`.

---

### Phase 5: CI/CD Workflows & Documentation

- [ ] **GitHub Actions (`.github/workflows/`):** Update all 14 workflows exporting `VOLT_API_URL` and `VOLT_API_P12_FILE` to export `F5XCProvider_URL` and `F5XCProvider_API_P12_FILE` (retain `VES_P12_PASSWORD`):
  - `aws-cloud-credentials-{apply,destroy}.yaml`
  - `aws-vpc-site-{apply,destroy}.yaml`
  - `azure-cloud-credentials-{apply,destroy}.yaml`
  - `azure-vnet-site-{apply,destroy}.yaml`
  - `bookinfo-smcn-{apply,destroy}.yaml`
  - `securemcn-{apply,destroy}.yaml`
  - `teachable-00-intro-{apply,destroy}.yaml`
  - `teachable-01-mcn-networkconnect-{apply,destroy}.yaml`
- [ ] **Documentation:** Update `VOLT_API_P12_FILE` references to `F5XCProvider_API_P12_FILE` (and document `F5XCProvider_URL` alongside `VES_P12_PASSWORD`) in:
  - `README.md` (lines 179–180)
  - `workflow-guides/api-security/f5-xc-apisec-on-ce-eks/automation.rst`
  - `workflow-guides/api-security/f5-xc-apisec-on-re-appconnect/automation.rst`
  - `workflow-guides/api-security/f5-xc-apisec-on-re/automation.md`
  - `workflow-guides/bot/deploy-botdefense-against-automated-threats-on-regional-edges-with-f5xc/automation-demo-guide.rst`
  - `workflow-guides/bot/deploy-botdefense-in-gcp-with-f5xc-bigip-connector/automation-demo-guide.rst`
  - `workflow-guides/smcn/genai-appconnect-waf/automation-workflow.rst`
  - `workflow-guides/smcn/genai-inference-at-the-edge/automation-user-guide.rst`
  - `workflow-guides/waf/f5-xc-waf-on-ce-multicloud/MCN-with-SMG/automation-demo-guide.rst`
  - `workflow-guides/waf/f5-xc-waf-on-ce/{aws,azure,gcp}/automation-demo-guide.rst`
  - `workflow-guides/waf/f5-xc-waf-on-k8s/automation-workflow.rst`
  - `workflow-guides/waf/f5-xc-waf-on-re-appconnect/{k8s/k8s,vm/vm}-automation-demo-guide.rst`
  - `workflow-guides/waf/f5-xc-waf-on-re/automation-demo-guide.rst`

---

### Phase 6: Final Verification Gate

Run all checks before merging:

1. **Zero remaining `volterraedge/volterra` provider/resource references:**
   ```bash
   grep -rnE --exclude-dir=.terraform --exclude-dir=.git --exclude='*.tfstate*' \
     'volterraedge/volterra|provider\s+"volterra"|(resource|data)\s+"volterra_' .
   ```
   *(Expected: 0 matches.)*
2. **Formatting & validation across all 15 Terraform directories:**
   ```bash
   terraform fmt -check -recursive
   for dir in \
     azure/networking \
     f5/xc/aws-cloud-credentials \
     f5/xc/aws-vpc-site \
     f5/xc/azure-cloud-credentials \
     teachable/00-intro/terraform/xc-credentials \
     teachable/01-mcn-networkconnect/terraform/enhanced-firewall \
     teachable/01-mcn-networkconnect/terraform/global-network \
     telemetry/f5-xc-telemetry-elk/logs/xc_glr \
     workflow-guides/smcn/app-delivery-fabric/terraform/workload \
     workflow-guides/smcn/genai-inference-at-the-edge/terraform \
     workflow-guides/smcn/mcn-distributed-apps-l3/terraform/gcp-site \
     workflow-guides/smcn/mcn-distributed-apps-l3/terraform/xc-config \
     workflow-guides/smcn/mcn-distributed-apps-l3/terraform/workload \
     workflow-guides/waf/f5-xc-waf-on-ce-multicloud/MCN-with-SMG/terraform/xc \
     xc; do
     terraform -chdir="$dir" init -upgrade -backend=false && terraform -chdir="$dir" validate
   done
   ```
3. **CI / live `terraform plan` smoke check** on representative stacks (`teachable/00-intro`, `f5/xc/aws-vpc-site`, `workflow-guides/smcn/mcn-distributed-apps-l3`, `xc/`).
