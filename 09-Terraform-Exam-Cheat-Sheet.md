[← README](./README.md) | [← Previous: Objective 8](./08-Hcp-Terraform-1.md) | [Next: 40 Mixed Scenarios →](./10-Terraform-Scenario-Based-Practice.md)

# Terraform Associate (004) Exam Cheat Sheet

A rapid one-pass revision sheet aligned to the **Terraform 1.12** exam baseline. Every table below maps back to Objectives 1 to 8 so you can review the entire blueprint in 15 minutes before exam day.

---

## 1. Terraform Feature Version Milestones (1.12 Baseline)

| Version | Feature to Recognise | Chapter |
|---|---|---|
| `0.12+` | Template directives (`%{ if }`, `%{ for }`), HCL2 expressions | [Obj 4p2](./04-Terraform-configuration-part-2.md) |
| `0.13+` | Input variable `validation {}` blocks; `count`/`for_each`/`depends_on` on `module` | [Obj 4p2](./04-Terraform-configuration-part-2.md), [Obj 5](./05-Terraform-modules.md) |
| `1.1+` | `moved {}` refactoring blocks; `nullable` on variables | [Obj 4p1](./04-Terraform-configuration-part-1.md), [Obj 6](./06-Terraform-state-management.md) |
| `1.2+` | `precondition`, `postcondition`, `replace_triggered_by`; `TF_TOKEN_<host>` CLI auth | [Obj 4p2](./04-Terraform-configuration-part-2.md), [Obj 8](./08-Hcp-Terraform-1.md) |
| `1.3+` | `optional(type, default)` in `object(...)` type constraints | [Obj 4p1](./04-Terraform-configuration-part-1.md) |
| `1.4+` | Built-in `terraform_data` resource (replaces `null_resource`) | [Obj 4p2](./04-Terraform-configuration-part-2.md) |
| `1.5+` | Declarative `import {}` blocks + `-generate-config-out`; `check {}` blocks | [Obj 4p2](./04-Terraform-configuration-part-2.md), [Obj 7](./07-Maintain-infrastructure-with-terraform.md) |
| `1.7+` | `removed {}` blocks (`lifecycle { destroy = false }`); `for_each` inside `import {}` | [Obj 6](./06-Terraform-state-management.md), [Obj 7](./07-Maintain-infrastructure-with-terraform.md) |
| `1.8+` | Provider-defined functions (`provider::<name>::<fn>()`) | [Obj 4p2](./04-Terraform-configuration-part-2.md) |
| `1.9+` | Cross-object references inside input variable `validation {}` blocks | [Obj 4p2](./04-Terraform-configuration-part-2.md) |
| `1.10+` | **Ephemeral values & `ephemeral` resource blocks**; S3 native **`use_lockfile = true`** | [Obj 4p2](./04-Terraform-configuration-part-2.md), [Obj 6](./06-Terraform-state-management.md) |
| `1.11+` | **Write-only arguments** (`*_wo` paired with `*_wo_version`, e.g., `password_wo`) | [Obj 4p2](./04-Terraform-configuration-part-2.md) |
| `1.12` | **004 Exam baseline**; S3 `dynamodb_table` emits deprecation warning -> `use_lockfile` | [Obj 6](./06-Terraform-state-management.md) |

---

## 2. Core CLI Commands & High-Frequency Flags

| Command | Key Purpose | Exam Trap to Avoid |
|---|---|---|
| `terraform init` | Downloads providers & remote modules, configures backend | `-upgrade` refreshes lockfile & remote modules; `-migrate-state` copies state; `-reconfigure` skips copy |
| `terraform validate` | Offline syntax, type, and reference check | Requires `init` first; does **not** contact cloud APIs or check formatting |
| `terraform fmt` | Rewrites canonical HCL formatting | Does **not** reorder arguments; `-diff` still writes files unless `-write=false` or `-check` is added |
| `terraform plan` | Refreshes state & previews actions (`+`, `~`, `-`, `-/+`) | Acquires a state lock by default; `-refresh-only` does **not** write state; `-out` unsupported in HCP Remote mode |
| `terraform apply` | Executes planned changes & updates state | `-refresh-only` updates state ONLY (never cloud infra); `-replace=<addr>` replaces deprecated `taint` |
| `terraform show` | Prints current state or a saved plan file | Without a plan arg, `show -json` outputs **current state** (documented, versioned JSON format!) |
| `terraform output` | Prints root module outputs only | `-raw` / `-json` reveal `sensitive = true` outputs; child outputs are never printed unless re-exported |
| `terraform console` | Interactive read-only expression/function tester | Evaluates against current config & state; makes zero changes |
| `terraform destroy` | Destroys all managed resources in reverse graph order | Equivalent to `terraform apply -destroy`; blocked if `prevent_destroy = true` is in config |

---

## 3. Configuration, Types, Expressions & Precedence (Obj 4)

| Topic | Quick Rule |
|---|---|
| **`resource` vs `data`** | `resource` manages full CRUD lifecycle (`TYPE.NAME.ATTR`, no `resource.` prefix); `data` is read-only (`data.TYPE.NAME.ATTR`) |
| **CLI Variable Precedence (high -> low)** | `-var` / `-var-file` > `*.auto.tfvars.json` > `*.auto.tfvars` > `terraform.tfvars.json` > `terraform.tfvars` > `TF_VAR_*` > `default` |
| **Auto-loaded `.tfvars`** | ONLY `terraform.tfvars(.json)` and `*.auto.tfvars(.json)`; `dev.tfvars` requires `-var-file=dev.tfvars` |
| **Complex Types** | `list(T)` = ordered, uniform; `set(T)` = unordered, unique (no `[0]`); `map(T)` = uniform values; `tuple([...])` = fixed-length mixed; `object({...})` = fixed named mixed keys |
| **Type Conversion** | Numeric strings like `"443"` auto-convert to `443` in `number` / `list(number)`; `map(any)` still unifies all values to one type |
| **`count` vs `for_each`** | `count` uses numeric indices (`[0]`) and shifts on middle deletes; `for_each` (`map` or `set(string)`) uses stable keys (`["web"]`) |
| **`dynamic` blocks** | Generates repeatable **nested blocks** (`ingress {}`) inside a resource/data/provider; NEVER generates top-level resources or `lifecycle` |
| **Key Functions** | `templatefile(path, map)` (any extension); `lookup(map, key, default)` (always 3 args); filter lists with `[for x in list : x if cond]` (no `filter()` fn); `cidrsubnet("10.0.0.0/16", 8, 2)` -> `"10.0.2.0/24"` |
| **Splat `[*]`** | Works on lists (`count`: `aws_instance.web[*].id`); for `for_each` maps, wrap in `values(aws_instance.web)[*].id` |

---

## 4. Dependencies, Lifecycle & Custom Conditions (Obj 4f & 4g)

| Mechanism | Scope / Where Defined | When Evaluated | Failure Action | Exam Trap |
|---|---|---|---|---|
| **Implicit dependency** | Attribute reference (`aws_vpc.main.id`) | Graph build | N/A | Always preferred over `depends_on` |
| **`depends_on`** | `resource`, `data`, `module` | Graph build | N/A | Controls **ordering ONLY**; does **NOT** trigger replacement! |
| **`create_before_destroy`** | `resource` `lifecycle {}` | Replacement | N/A | Fails on fixed unique names; propagates to upstream dependencies |
| **`prevent_destroy`** | `resource` `lifecycle {}` | Plan/destroy | **Error** | Protection disappears if the `resource` block itself is deleted |
| **`ignore_changes`** | `resource` `lifecycle {}` | Plan diff | N/A | Accepts attribute list or `all` |
| **`replace_triggered_by`** (`1.2+`) | `resource` `lifecycle {}` | Plan | Replaces resource | Accepts **managed resources & attributes ONLY** (NO data sources!) |
| **Variable `validation`** (`0.13+`) | Inside `variable {}` | Plan | **Error** | Cross-object refs allowed in `1.9+`; multiple blocks allowed |
| **`precondition`** (`1.2+`) | `resource`/`data` `lifecycle {}`, or `output {}` | **Before** create/read/export | **Error** | Cannot reference `self` |
| **`postcondition`** (`1.2+`) | `resource`/`data` `lifecycle {}` | **After** create/read | **Error** | Can use `self`; **NEVER rolls back** created/updated resource! |
| **`check` (`assert`)** (`1.5+`) | Top-level `check "<name>" {}` | **End** of `plan`/`apply` | **Warning only** | May hold 1 scoped `data` source; never blocks `apply` |

---

## 5. Sensitive Data, Ephemeral Values, Write-Only & Vault (Obj 4h)

| Feature | CLI / UI Redacted? | Stored in State / Plan? | Key Rule |
|---|---|---|---|
| **`sensitive = true`** | Yes (`(sensitive value)`) | **YES (plaintext!)** | Propagates to derived expressions; `terraform output -raw/-json` reveals it |
| **`ephemeral = true` / `ephemeral` block** (`1.10+`) | Yes (omitted) | **No** | Valid ONLY in **7 contexts**: write-only args, ephemeral vars, locals (auto-ephemeral), other ephemeral resources, **child-module** ephemeral outputs (NOT root outputs!), `provider` blocks, `provisioner`/`connection` blocks |
| **Write-only args (`*_wo`)** (`1.11+`) | Yes (omitted) | **No** | Sent to provider API then discarded; rotate by incrementing companion `*_wo_version` (e.g., `password_wo_version`) |
| **Vault `data` source** | Short-lived TTL | **YES (in state!)** | Eliminates *long-lived* static keys, but still writes short-lived creds to state |
| **Vault `ephemeral` resource** (`v5.0+`) | Short-lived / secretless | **No** | e.g., `ephemeral "vault_kv_secret_v2"` / `ephemeral "vault_aws_access_credentials"`; zero secrets in state |

---

## 6. Modules, State, Maintenance & Logging (Obj 5, 6 & 7)

| Area | Essential Exam Facts |
|---|---|
| **Module sources (`5a`)** | Local MUST start with `./` or `../` (read directly from disk). Public Registry: `NAMESPACE/NAME/PROVIDER`. Private Registry: `HOSTNAME/NAMESPACE/NAME/PROVIDER` (hostname required!). Submodules: `//`. Git pins via `?ref=<tag\|branch\|sha>` (never `version`). |
| **Module scope & providers (`5b`/`5c`)** | Strictly isolated namespaces; siblings route through parent; root cannot read `module.x.aws_vpc.main.id` (must use `output`). Child inherits default providers; pass aliases via plural **`providers = { aws = aws.west }`**. Valid module meta-args: `source`, `version`, `count`, `for_each`, `depends_on`, `providers` (NO `lifecycle`!). |
| **Providers vs Modules versioning (`5d`)** | **`.terraform.lock.hcl` locks PROVIDERS ONLY, NEVER modules!** Pin module `version` or `?ref=` in code; upgrade with `terraform init -upgrade`. |
| **Backends & Locking (`6a`/`6b`/`6c`)** | `local` locks via single-host OS APIs (not shared); `.backup` appears starting on 2nd write. S3 locking in 1.12 = **`use_lockfile = true`** (`dynamodb_table` is **deprecated**). No vars in `backend {}` (use `-backend-config`). `cloud` and `backend` are mutually exclusive. Answering `no` to migration leaves local state intact. Failed remote write creates `errored.tfstate`. |
| **`terraform_remote_state` (`6c`)** | Reads root `outputs` only, **but requires read access to entire remote state snapshot**! Prefer `tfe_outputs` (HCP) or SSM Parameter Store. |
| **Refactoring & Import (`6d`/`7a`)** | Prefer **`moved {}`** (`1.1+`) over `state mv`; prefer **`removed { lifecycle { destroy = false } }`** (`1.7+`) over `state rm` (default `destroy = true` destroys!). Prefer **`import {}`** (`1.5+`, `for_each` `1.7+`, `-generate-config-out` needs review) alongside supported `terraform import` CLI. Always check Registry `## Import` docs first (e.g., `local_file` cannot import; `random_string` can). |
| **State CLI & Logging (`7b`/`7c`)** | `state list` includes cached `data` sources; `state push` checks `lineage` + `serial` (unless `-force`). Logging env vars: `TF_LOG`, `TF_LOG_CORE`, `TF_LOG_PROVIDER`, `TF_LOG_PATH` (requires a log level!). Levels: **`TRACE` > `DEBUG` > `INFO` > `WARN` > `ERROR`**. `terraform show -json` is versioned/stable; **`TF_LOG=JSON` is unstable**. Verbose logs can leak secrets! |

---

## 7. HCP Terraform Quick Reference (Obj 8)

| Topic | Essential Exam Facts |
|---|---|
| **Hierarchy & Workspaces** | Organization > Projects > Workspaces. **HCP workspaces** = independent deployments (separate VCS, vars, RBAC, TF version); **CLI workspaces** = alternate state files in one folder. |
| **Workflows & Modes** | **VCS-driven** (PR = speculative plan; merge = run), **CLI-driven** (`cloud {}`), **API-driven** (`/api/v2/runs`). Modes: **Remote** (full governance, no `-out=tfplan`), **Local** (state & lock only), **Agent** (private networks). |
| **CLI Auth** | `terraform login` (`~/.terraform.d/credentials.tfrc.json`) or **`TF_TOKEN_app_terraform_io`** (`1.2+`). (`TFE_TOKEN` is for the `tfe` provider, NOT Terraform CLI!) |
| **Variable Precedence (high -> low)** | **Priority sets** (`Global` > `Org Project` > `Org Workspace` > `Project-owned Project` > `Project-owned Workspace`) > CLI `-var`/`-var-file` > CLI `TF_VAR_*` > Workspace-specific > Non-priority sets (project-owned > org-owned; workspace > project > global; lexical tie-break) > `*.auto.tfvars` > `terraform.tfvars` > `default`. |
| **Governance & Integrations** | **Team RBAC:** additive union, cascades Project -> Workspace. **Sentinel / OPA** (`input.plan.resource_changes`): `hard-mandatory`, `soft-mandatory` (overridable), `advisory`. **Run Tasks** (3rd-party hooks at `pre-plan`, `post-plan`, `pre-apply`, `post-apply`): `mandatory`, `advisory`. **Run Triggers:** fire on successful upstream `apply`. **Health Assessments:** Drift Detection + Continuous Validation. **Dynamic Creds:** OIDC (`TFC_AWS_PROVIDER_AUTH` + `TFC_AWS_RUN_ROLE_ARN`). Exclude upload files with `.terraformignore`. |

---

## 8. Deprecated Features: Recognise and Avoid

| Deprecated | Use Instead (Terraform 1.12) |
|---|---|
| `dynamodb_table` in `backend "s3"` | `use_lockfile = true` |
| `terraform refresh` | `terraform plan -refresh-only` / `terraform apply -refresh-only` |
| `terraform taint` | `terraform apply -replace="<ADDRESS>"` |
| 2-argument `lookup(map, key)` | `map[key]` or 3-argument `lookup(map, key, default)` |
| Inline `acl = "private"` on `aws_s3_bucket` | Separate S3 ownership/ACL/public-access-block resources |
| `TFE_TOKEN` for Terraform CLI `cloud {}` auth | `TF_TOKEN_app_terraform_io` or `terraform login` |

Next up: [40 Mixed Scenario-Based Practice Questions](./10-Terraform-Scenario-Based-Practice.md)
