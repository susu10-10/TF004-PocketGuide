[← README](./README.md) | [← Previous: Exam Cheat Sheet](./09-Terraform-Exam-Cheat-Sheet.md) | [Next: Troubleshooting Guide →](./11-Terraform-Troubleshooting-Guide.md)

# Mixed Scenario-Based Practice Exam (40 Questions)

*These are 40 original certification-style practice questions aligned to the **Terraform 1.12** baseline and the Terraform Associate (004) objectives. They are not official HashiCorp exam questions. Objectives are shuffled across every set with no topic labels on the questions so you can practice under realistic exam conditions. Scenarios stay cloud-agnostic (focusing on Terraform concepts rather than cloud-vendor trivia), except where Terraform 1.12 explicitly updates a built-in backend such as `backend "s3"`.*

Take one 10-question set at a time (aim for 10 to 12 minutes per set) and jot down your answers before opening the answer key. Objective tags are hidden inside each answer key so you know which chapter to review afterward.

- [Set 1 (`MIX-Q01` to `MIX-Q10`)](#set-1-mix-q01-to-mix-q10)
- [Set 2 (`MIX-Q11` to `MIX-Q20`)](#set-2-mix-q11-to-mix-q20)
- [Set 3 (`MIX-Q21` to `MIX-Q30`)](#set-3-mix-q21-to-mix-q30)
- [Set 4 (`MIX-Q31` to `MIX-Q40`)](#set-4-mix-q31-to-mix-q40)

---

## Set 1 (`MIX-Q01` to `MIX-Q10`)

#### Question MIX-Q01 (`single`)
You declare `variable "allowed_ports" { type = list(number) }`. Which value fails Terraform's type validation?
- A. `[80, 443]`
- B. `[80, "443"]`
- C. `[]`
- D. `[80, "https"]`

#### Question MIX-Q02 (`single`)
You refactor `resource "cloud_bucket" "data"` into a child module (`module.storage.cloud_bucket.data`) in a Git-driven CI pipeline. How do you ensure `terraform apply` updates the state address cleanly during review without destroying the existing storage bucket?
- A. Add `lifecycle { prevent_destroy = true }` and delete the old resource.
- B. Add a declarative `moved { from = cloud_bucket.data; to = module.storage.cloud_bucket.data }` block to configuration.
- C. Run `terraform apply -refresh-only`.
- D. Add a `removed` block with `destroy = true`.

#### Question MIX-Q03 (`single`)
A junior engineer manually adds an inbound port 22 rule to a managed cloud firewall through the provider's web console during an incident, and nobody updates the `.tf` files. What happens the next time a teammate runs `terraform apply` (with default flags)?
- A. Terraform detects the manual rule and automatically edits the `.tf` files to preserve it.
- B. Terraform refreshes state from the provider, detects drift from the `.tf` configuration, and plans to remove the manual rule to restore desired state.
- C. Terraform refuses to run until `terraform refresh` is executed manually.
- D. Terraform deletes and recreates the entire network.

#### Question MIX-Q04 (`single`)
You want to reference version `2.1.0` of a private module named `network` for a `cloud` provider hosted inside your company's HCP Terraform private registry (`acme-corp`). Which `module` block is valid?
- A. `source = "acme-corp/network/cloud"` with `version = "2.1.0"`
- B. `source = "app.terraform.io/acme-corp/network/cloud"` with `version = "2.1.0"`
- C. `source = "git::https://app.terraform.io/acme-corp/network/cloud"` with `version = "2.1.0"`
- D. `source = "./acme-corp/network/cloud"` with `version = "2.1.0"`

#### Question MIX-Q05 (`single`)
A team migrates a pipeline from an object-storage remote backend to an HCP Terraform workspace configured in **Remote** execution mode. Their CI script fails on `terraform plan -out=tfplan`. Why?
- A. `-out` requires `TF_WORKSPACE` to be unset.
- B. HCP Terraform Remote operations do not support saving local binary plan files (`-out=tfplan`); plans are stored and applied remotely inside HCP Terraform runs.
- C. `-out` only works with `terraform destroy`.
- D. Remote mode requires a `backend` block alongside `cloud {}`.

#### Question MIX-Q06 (`single`)
An engineer adds `depends_on = [cloud_firewall.web]` to `cloud_server.app` expecting `cloud_server.app` to be destroyed and recreated whenever `cloud_firewall.web` changes. When the firewall changes, `cloud_server.app` is untouched. Why?
- A. `depends_on` only works on `data` sources, not `resource` blocks.
- B. `depends_on` controls creation and destruction ordering only; forcing replacement when another managed resource changes requires `lifecycle { replace_triggered_by = [...] }`.
- C. `depends_on` is deprecated and ignored.
- D. `depends_on` is ignored unless `create_before_destroy = true` is also set.

#### Question MIX-Q07 (`single`)
After a network outage during `terraform apply` against a remote backend, Terraform writes `errored.tfstate` locally. Before running `terraform state push errored.tfstate`, what safety step should you take, and what built-in guardrails does `state push` enforce by default?
- A. Back up current remote state with `terraform state pull > backup.tfstate` first; by default `state push` verifies matching `lineage` and a higher `serial` before overwriting (unless `-force` is passed).
- B. Delete the remote state store first; `state push` has no built-in checks.
- C. Run `terraform state push -force` immediately so `lineage` is ignored.
- D. Run `terraform validate` on `errored.tfstate`.

#### Question MIX-Q08 (`single`)
A single virtual server (`cloud_server.worker[2]`) has entered a corrupted OS state and must be recreated on the next apply, even though its HCL configuration has not changed. Which command should you run?
- A. `terraform taint cloud_server.worker[2]` followed by `terraform apply`
- B. `terraform apply -replace='cloud_server.worker[2]'`
- C. `terraform state rm 'cloud_server.worker[2]'` followed by `terraform apply`
- D. `terraform plan -refresh-only`

#### Question MIX-Q09 (`single`)
A team uses the built-in `backend "s3"` and wants S3-native state locking without maintaining a separate DynamoDB table. Which `backend "s3"` configuration is recommended?
- A. Set `dynamodb_table = "none"`
- B. Set `use_lockfile = true` (alongside `encrypt = true`)
- C. Omit locking attributes because `backend "s3"` automatically locks by default
- D. Set `enable_s3_lock = true`

#### Question MIX-Q10 (`single`)
An auditor opens your remote `terraform.tfstate` file and finds a database password in plaintext even though both `variable "db_password"` and `output "db_password"` are marked `sensitive = true`. How can you configure Terraform so the password is never written to state or saved plan files?
- A. Add `encrypt = true` inside the `variable "db_password"` block.
- B. Supply the password via an `ephemeral` variable or `ephemeral` resource (such as `ephemeral "random_password"` or `ephemeral "vault_kv_secret_v2"`) into a provider write-only argument (`password_wo` paired with `password_wo_version`).
- C. Move the password into a `locals` block and mark the resource `sensitive = true`.
- D. Run `terraform apply -no-state-secrets`.

<details>
<summary>Show Answers and Explanations (Set 1: MIX-Q01 to MIX-Q10)</summary>

- **MIX-Q01: D (`[80, "https"]`)**
  - **Objective:** `Obj 4d`
  - **Explanation:** Terraform automatically converts numeric strings like `"443"` into the number `443` (**B** is valid!), and an empty list (**C**) matches `list(number)`. `"https"` (**D**) cannot be converted to a number and fails validation.
  - **Source:** [Type Constraints (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/type-constraints)

- **MIX-Q02: B (`moved` block)**
  - **Objective:** `Obj 6d`
  - **Explanation:** A `moved` block (Terraform 1.1+) is version-controlled, visible in `terraform plan` during PR review, and safely renames the state address without recreating the storage bucket.
  - **Source:** [State Refactoring (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/refactoring)

- **MIX-Q03: B**
  - **Objective:** `Obj 1b + 3d`
  - **Explanation:** On `apply`, Terraform refreshes state from the provider, discovers the out-of-band rule, compares reality to your `.tf` files, and proposes removing the manual rule to match your declared configuration. Terraform never rewrites your `.tf` source files (**A**), deprecated `terraform refresh` (**C**) is unnecessary, and it updates the rule rather than destroying the entire network (**D**).
  - **Source:** [Manage Resource Drift](https://developer.hashicorp.com/terraform/tutorials/state/resource-drift)

- **MIX-Q04: B (`app.terraform.io/acme-corp/network/cloud` + `version = "2.1.0"`)**
  - **Objective:** `Obj 5a + 5d`
  - **Explanation:** Private Registry module sources MUST include the registry hostname (`<HOSTNAME>/<NAMESPACE>/<NAME>/<PROVIDER>`). Without `app.terraform.io/` (**A**), Terraform searches the public Registry. Git URLs (**C**) and local paths (**D**) do not support the `version` argument.
  - **Source:** [Module Sources: Terraform Registry (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/sources#terraform-registry)

- **MIX-Q05: B**
  - **Objective:** `Obj 8a + 3d`
  - **Explanation:** Remote operations execute and retain plans securely inside HCP Terraform's workers, so saving a local `-out=tfplan` binary file is unsupported.
  - **Source:** [Remote Operations](https://developer.hashicorp.com/terraform/cloud-docs/run/remote-operations)

- **MIX-Q06: B**
  - **Objective:** `Obj 4f`
  - **Explanation:** `depends_on` only tells Terraform *what order* to run operations in; it never forces replacement when an upstream object changes. Use `lifecycle { replace_triggered_by = [...] }` for forced replacements.
  - **Source:** [The `depends_on` Meta-Argument (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/depends_on)

- **MIX-Q07: A**
  - **Objective:** `Obj 7b + 6d`
  - **Explanation:** Always back up remote state with `terraform state pull` first. By default, `terraform state push` checks `lineage` and `serial` so you do not accidentally clobber a newer or unrelated state unless you dangerously override it with `-force`.
  - **Source:** [Command: state push (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state/push)

- **MIX-Q08: B (`terraform apply -replace='cloud_server.worker[2]'`)**
  - **Objective:** `Obj 3d + 3e`
  - **Explanation:** `-replace` is the modern, plan-integrated replacement for deprecated `terraform taint` (**A**). Using `state rm` (**C**) would orphan the broken server rather than destroying and replacing it, and `-refresh-only` (**D**) never replaces resources.
  - **Source:** [Command: apply `-replace` (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/apply#replace-address)

- **MIX-Q09: B (`use_lockfile = true`)**
  - **Objective:** `Obj 6b`
  - **Explanation:** S3-native state locking (`use_lockfile = true`, Terraform 1.10+/1.12) creates `.tflock` objects directly inside S3 with no DynamoDB table required. S3 locking is opt-in (**C** is false), and **A** and **D** are invalid arguments.
  - **Source:** [Backend Type: s3 (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/s3)

- **MIX-Q10: B**
  - **Objective:** `Obj 4h`
  - **Explanation:** `sensitive = true` only redacts CLI/UI output. Keeping a password completely out of `terraform.tfstate` requires combining **ephemeral values/resources** (1.10+) with **write-only arguments** (`*_wo` + `*_wo_version`, 1.11+). The options in **A**, **C**, and **D** do not exist or still persist to state.
  - **Source:** [Write-Only Arguments (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data/write-only)

</details>

---

## Set 2 (`MIX-Q11` to `MIX-Q20`)

#### Question MIX-Q11 (`single`)
You create three resources with `resource "cloud_bucket" "logs" { for_each = toset(["api", "web", "auth"]) ... }`. Which expression returns a list of all three bucket IDs?
- A. `cloud_bucket.logs[*].id`
- B. `values(cloud_bucket.logs)[*].id`
- C. `cloud_bucket.logs[0..2].id`
- D. `keys(cloud_bucket.logs)[*].id`

#### Question MIX-Q12 (`single`)
You need to hand off a shared resource (`cloud_dns_zone.shared`) to another team's Terraform workspace. You delete its `resource` block from your repo and want `terraform apply` to stop tracking the resource **without deleting the real object**. Which block achieves this declaratively?
- A. `removed { from = cloud_dns_zone.shared }` (omitting `lifecycle`)
- B. `removed { from = cloud_dns_zone.shared; lifecycle { destroy = false } }`
- C. `moved { from = cloud_dns_zone.shared; to = external }`
- D. `import { from = cloud_dns_zone.shared; destroy = false }`

#### Question MIX-Q13 (`single`)
Your team commits `.terraform.lock.hcl` to Git. A teammate clones the repository on a new laptop and runs `terraform init`. Which dependency versions are guaranteed by `.terraform.lock.hcl`?
- A. Both Terraform provider versions and Terraform Registry module versions
- B. Terraform provider versions and package checksums only (module versions are not recorded in the lock file)
- C. Terraform CLI binary versions only
- D. Only local path modules and input variable defaults

#### Question MIX-Q14 (`single`)
A teammate splits a monolithic config into two sibling child modules (`module.network` and `module.app`). Inside `modules/app/main.tf`, they write `subnet_id = module.network.public_subnet_id`, and `terraform validate` fails. Why?
- A. Child modules cannot use `subnet_id` arguments.
- B. Sibling modules are isolated namespaces and cannot reference each other directly; the root module must pass `subnet_id = module.network.public_subnet_id` into `module "app"` as an input variable.
- C. `module.network` must use `count = 1` first.
- D. You must put `depends_on = [module.network]` inside `modules/app/main.tf`.

#### Question MIX-Q15 (`single`)
How do **Sentinel/OPA Policy Sets** differ from **Run Tasks** in HCP Terraform?
- A. Policy Sets evaluate native Sentinel or OPA Rego policies with 3 enforcement levels (`hard-mandatory`, `soft-mandatory`, `advisory`), whereas Run Tasks invoke external third-party webhook services at 4 lifecycle stages (`pre-plan`, `post-plan`, `pre-apply`, `post-apply`) with 2 enforcement levels (`mandatory`, `advisory`).
- B. Run Tasks replace state locking, whereas Policy Sets replace variable sets.
- C. Policy Sets only run after `apply`, whereas Run Tasks only run before `init`.
- D. Both have identical enforcement levels and only run in Local execution mode.

#### Question MIX-Q16 (`single`)
Which reference is **NOT** allowed inside a resource's `lifecycle { replace_triggered_by = [...] }` list?
- A. `cloud_firewall.app.id`
- B. `terraform_data.release_trigger`
- C. `data.cloud_image.ubuntu.id`
- D. `random_id.trigger` (managed resource)

#### Question MIX-Q17 (`single`)
A provider plugin is returning an unexplained HTTP 500 error during `terraform apply`, and you want to capture **provider-only** trace logs into `./provider.log` without flooding the log with Terraform Core internals. Which environment variables should you export?
- A. `export TF_LOG_PATH=./provider.log` only
- B. `export TF_LOG_PROVIDER=TRACE` and `export TF_LOG_PATH=./provider.log`
- C. `export TF_LOG_CORE=TRACE` and `export TF_LOG_PATH=./provider.log`
- D. `export TF_LOG_PROVIDER=VERBOSE` and `export TF_LOG_FILE=./provider.log`

#### Question MIX-Q18 (`single`)
A developer runs `terraform show -json > snapshot.json` in a directory containing an applied local state and no plan file argument. What is written into `snapshot.json`?
- A. The diff from the most recent `terraform plan`
- B. A documented, versioned JSON representation of the current Terraform state
- C. The raw provider plugin logs in JSON format
- D. An error because `terraform show -json` requires a saved `tfplan` file

#### Question MIX-Q19 (`single`)
Alice starts a long-running `terraform apply` against a locking remote backend. While it runs, Bob runs `terraform plan` (with default flags) against the same workspace and sees `Error acquiring the state lock`. Why did Bob's read-only `plan` get blocked?
- A. `terraform plan` always writes new resources to the cloud provider.
- B. By default, `terraform plan` refreshes state and acquires a state lock to ensure consistent reads unless `-lock=false` is explicitly passed.
- C. Bob does not have read permissions on the remote backend.
- D. State locks only release after `terraform destroy`.

#### Question MIX-Q20 (`multi(2)`)
In which TWO places can you validly reference an `ephemeral` value without causing a validation error? (Select TWO)
- A. A child module `output` block marked `ephemeral = true`
- B. A root module `output` block marked `ephemeral = true`
- C. A `provider` configuration block (such as passing a short-lived auth token)
- D. A standard persistent resource argument such as `local_file.content`

<details>
<summary>Show Answers and Explanations (Set 2: MIX-Q11 to MIX-Q20)</summary>

- **MIX-Q11: B (`values(cloud_bucket.logs)[*].id`)**
  - **Objective:** `Obj 4b + 4e`
  - **Explanation:** A `for_each` resource produces a **map** keyed by string, so direct splat `[*]` (**A**) fails. Wrapping with `values(...)` converts the map values into a list so `[*].id` works cleanly (`keys()` in **D** returns strings, not resource objects, and `0..2` in **C** is invalid syntax).
  - **Source:** [Splat Expressions (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/splat)

- **MIX-Q12: B (`removed { from = cloud_dns_zone.shared; lifecycle { destroy = false } }`)**
  - **Objective:** `Obj 6d`
  - **Explanation:** In a Terraform 1.7+ `removed` block, `destroy` defaults to `true` (**A** would DELETE the real resource!). Explicitly setting `lifecycle { destroy = false }` removes the resource from state while leaving the underlying infrastructure untouched.
  - **Source:** [Removing Resources (`removed`, v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/resources/syntax#removing-resources)

- **MIX-Q13: B**
  - **Objective:** `Obj 2a + 5d`
  - **Explanation:** `.terraform.lock.hcl` locks provider versions and cryptographic hashes ONLY; it never records Terraform module versions (**A**), CLI binaries (**C**), or variable defaults (**D**). Always pin module `version` (or `?ref=`) directly in your `module` blocks.
  - **Source:** [Dependency Lock File (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/files/dependency-lock)

- **MIX-Q14: B**
  - **Objective:** `Obj 5b + 5c`
  - **Explanation:** Sibling modules cannot see each other. The root module must read `module.network.public_subnet_id` and pass it into `module "app"` through an input variable.
  - **Source:** [Module Composition (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/composition)

- **MIX-Q15: A**
  - **Objective:** `Obj 8b`
  - **Explanation:** Sentinel/OPA Policy Sets evaluate native policies with `hard-mandatory`, `soft-mandatory`, and `advisory`, while Run Tasks call external third-party webhook services across `pre-plan`, `post-plan`, `pre-apply`, and `post-apply` with `mandatory` or `advisory` enforcement.
  - **Source:** [Run Tasks](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/settings/run-tasks)

- **MIX-Q16: C (`data.cloud_image.ubuntu.id`)**
  - **Objective:** `Obj 4f`
  - **Explanation:** `replace_triggered_by` accepts **managed resources**, resource instances, and managed resource attributes ONLY. It rejects `data` sources (**C**), variables, and locals.
  - **Source:** [The `lifecycle` Meta-Argument (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/lifecycle#replace_triggered_by)

- **MIX-Q17: B (`TF_LOG_PROVIDER=TRACE` and `TF_LOG_PATH=./provider.log`)**
  - **Objective:** `Obj 7c`
  - **Explanation:** `TF_LOG_PROVIDER` isolates provider plugin logs (without Core noise), and `TF_LOG_PATH` writes them to a file. `TF_LOG_PATH` alone (**A**) writes nothing without a level set, `TF_LOG_CORE` (**C**) logs Core instead of providers, and `VERBOSE` / `TF_LOG_FILE` (**D**) do not exist. Remember to `unset` both variables and scrub secrets afterward!
  - **Source:** [Debugging Terraform (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/debugging)

- **MIX-Q18: B**
  - **Objective:** `Obj 3d + 7b`
  - **Explanation:** Without a saved plan file argument, `terraform show -json` renders the **current state** using Terraform's documented, versioned JSON output schema (`format_version`).
  - **Source:** [Command: show (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/show)

- **MIX-Q19: B**
  - **Objective:** `Obj 6b`
  - **Explanation:** `terraform plan` acquires a state lock by default so state cannot shift while Terraform refreshes and plans. Passing `-lock-timeout=5m` makes Bob wait safely until Alice finishes (avoid `-lock=false` unless doing emergency inspection).
  - **Source:** [State Locking (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/locking)

- **MIX-Q20: A, C**
  - **Objective:** `Obj 4h`
  - **Explanation:** Ephemeral values are valid in 7 contexts including **child module** `ephemeral = true` outputs (**A**) and `provider` blocks (**C**). **Root module** outputs (**B**) cannot be `ephemeral = true` because root outputs persist to state, and persistent resource arguments (**D**) are also forbidden.
  - **Source:** [Ephemeral Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data/ephemeral)

</details>

---

## Set 3 (`MIX-Q21` to `MIX-Q30`)

#### Question MIX-Q21 (`single`)
A team creates four subnets using `count = length(var.subnet_cidrs)`. When they delete the second CIDR block from the list, `terraform plan` threatens to destroy and recreate the third and fourth subnets in production. Why did this happen, and how should they prevent it long-term?
- A. `count` assigns numeric indices (`[0]`, `[1]`, `[2]`, `[3]`) that shift when an earlier element is removed; refactor to `for_each` with stable map keys (using `moved` blocks to avoid recreation).
- B. `count` does not support lists of strings; switch to `dynamic` blocks.
- C. `count` ignores implicit dependencies; add `depends_on`.
- D. Terraform always recreates every subnet whenever any CIDR changes.

#### Question MIX-Q22 (`single`)
An engineer adds an `import` block targeting `local_file.existing` and runs `terraform plan`, but Terraform fails with an error stating the resource does not support import. Why?
- A. `import` blocks only work with cloud providers, never local or utility providers.
- B. Not all provider resource types implement `ImportState`; `hashicorp/local`'s `local_file` does not support import, so you must verify a resource's Registry `## Import` documentation before importing.
- C. You must run `terraform import` CLI before writing an `import` block.
- D. `import` blocks require HCP Terraform Remote execution mode.

#### Question MIX-Q23 (`single`)
You need to deploy the exact same reusable child module `modules/storage_archive` into two regions (`region_a` and `region_b`) from one root module using the same provider type (`cloud`). What is the recommended Terraform pattern?
- A. Duplicate the child module folder and hardcode a `provider "cloud"` block inside each copy.
- B. Define a default `provider "cloud"` and an aliased `provider "cloud" { alias = "region_b" }` in the root module, and pass `providers = { cloud = cloud.region_b }` to the second `module` block.
- C. Pass `provider = cloud.region_b` (singular) directly on the second `module` block.
- D. Set the region environment variable twice in `terraform.tfvars`.

#### Question MIX-Q24 (`multi(2)`)
Which TWO statements about `module` blocks are **FALSE**? (Select TWO)
- A. A `module` block supports `count` and `for_each`.
- B. A `module` block supports a nested `lifecycle { prevent_destroy = true }` block.
- C. A `module` block supports `depends_on`.
- D. A `module` block supports `version` for Git-sourced modules (`git::https://...`).

#### Question MIX-Q25 (`single`)
In HCP Terraform, `var.region` is defined in four places: `"region-1"` in a non-priority global variable set, `"region-2"` in a non-priority project-scoped variable set, `"region-3"` as a workspace-specific variable, and `"region-4"` in an organization-wide **Priority Variable Set**. Which value does the workspace use?
- A. `"region-1"`
- B. `"region-2"`
- C. `"region-3"`
- D. `"region-4"`

#### Question MIX-Q26 (`single`)
During `terraform apply`, Terraform creates a new `cloud_server.web`, evaluates its `lifecycle { postcondition { ... } }`, and the postcondition fails because `self.public_ip` is empty. What is the state of `cloud_server.web` immediately after `apply` exits with an error?
- A. Terraform automatically destroys and rolls back `cloud_server.web` so no orphaned server remains.
- B. `cloud_server.web` remains created and recorded in state, and Terraform halts the run so downstream dependent resources are not created or updated on top of it.
- C. Terraform converts the failed postcondition into a warning and continues creating downstream resources.
- D. Terraform deletes `terraform.tfstate` to force a fresh start.

#### Question MIX-Q27 (`single`)
How does `terraform show -json` compare to `TF_LOG=JSON`?
- A. Both produce unstable formats that should never be used in CI scripts.
- B. `terraform show -json` outputs a documented, versioned JSON schema (`format_version`) intended for external tooling, whereas `TF_LOG=JSON` outputs internal diagnostic logs whose schema is unstable across versions.
- C. `TF_LOG=JSON` is stable for production parsers, whereas `terraform show -json` is unstable.
- D. Both output identical state JSON.

#### Question MIX-Q28 (`multi(2)`)
You declare `data "cloud_network" "shared" { default = true }` and `resource "cloud_subnet" "app" { ... }`. Which TWO expressions correctly reference attributes from these blocks? (Select TWO)
- A. `resource.cloud_subnet.app.id`
- B. `cloud_subnet.app.id`
- C. `data.cloud_network.shared.id`
- D. `cloud_network.shared.id`

#### Question MIX-Q29 (`single`)
You want to reuse one Terraform codebase across `dev`, `staging`, and `prod`, each using a different remote state bucket and key. Because a `backend` block forbids `var.state_bucket`, how do you pass environment-specific backend settings cleanly?
- A. Use `locals {}` inside the `backend` block.
- B. Omit environment-specific attributes from the `backend` block and pass an environment-specific `.tfbackend` file with `terraform init -backend-config=prod.tfbackend`.
- C. Put three `backend` blocks in `main.tf` with `count`.
- D. Export `TF_BACKEND_BUCKET=my-prod-bucket`.

#### Question MIX-Q30 (`single`)
Your team reads secrets from HashiCorp Vault during Terraform runs. How does an `ephemeral` Vault resource (such as `ephemeral "vault_kv_secret_v2"`) improve upon a classic `data` source (`data "vault_kv_secret_v2"`)?
- A. Only the `data` source can read from Vault; the `ephemeral` resource only generates local random strings.
- B. Both read secrets from Vault during a run, but the `data` source persists the fetched secret into `terraform.tfstate`, whereas the `ephemeral` resource omits it from state and saved plan files completely.
- C. The `ephemeral` resource does not require a `provider "vault"` block.
- D. The `data` source cannot be referenced inside another block.

<details>
<summary>Show Answers and Explanations (Set 3: MIX-Q21 to MIX-Q30)</summary>

- **MIX-Q21: A**
  - **Objective:** `Obj 4e`
  - **Explanation:** Deleting element `1` from a `count`-backed list shifts elements `2` and `3` down to `[1]` and `[2]`, causing destructive diffs. Switching to `for_each` with stable keys (plus `moved` blocks to transition state cleanly) solves index shifting permanently.
  - **Source:** [The `for_each` Meta-Argument (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/for_each)

- **MIX-Q22: B**
  - **Objective:** `Obj 7a`
  - **Explanation:** Import support is implemented per resource type by each provider. `hashicorp/local`'s `local_file` does not implement `ImportState`, whereas resources such as `hashicorp/random`'s `random_string` (or supported cloud resources) document an `## Import` section on the Registry.
  - **Source:** [Import Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/import)

- **MIX-Q23: B**
  - **Objective:** `Obj 2c + 5c`
  - **Explanation:** Root modules own provider configurations and pass aliased providers to child modules using the plural `providers = { cloud = cloud.region_b }` map. Hardcoding `provider` blocks in child modules (**A**) hurts reuse, singular `provider` (**C**) is invalid on `module` blocks, and `terraform.tfvars` (**D**) cannot define two aliases.
  - **Source:** [Providers Within Modules (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/providers)

- **MIX-Q24: B, D**
  - **Objective:** `Obj 5c`
  - **Explanation:** The question asks which TWO are **FALSE**: `module` blocks do **NOT** support `lifecycle` (**B** is false), and `version` is ONLY valid for Registry modules, never Git sources which use `?ref=` (**D** is false). Both **A** and **C** are true.
  - **Source:** [Module Block Syntax (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/syntax)

- **MIX-Q25: D (`"region-4"`, Priority Variable Set)**
  - **Objective:** `Obj 8c`
  - **Explanation:** A **Priority Variable Set** sits at the very top of HCP Terraform's variable precedence ladder, overriding workspace-specific variables, non-priority project/global variable sets, and even CLI `-var` flags.
  - **Source:** [Variable Precedence](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/variables#precedence)

- **MIX-Q26: B**
  - **Objective:** `Obj 4g`
  - **Explanation:** Terraform **never rolls back** a created resource on a failed `postcondition` (**A** is the #1 postcondition exam trap!). Instead, Terraform saves the created resource in state, returns an error, and stops dependent resources from running.
  - **Source:** [Custom Conditions (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/custom-conditions#preconditions-and-postconditions)

- **MIX-Q27: B**
  - **Objective:** `Obj 7b + 7c`
  - **Explanation:** `terraform show -json` uses a documented, versioned JSON format built for external tooling, whereas `TF_LOG=JSON` emits internal diagnostic log streams whose format is not guaranteed stable across releases.
  - **Source:** [JSON Output Format (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/json-format)

- **MIX-Q28: B, C**
  - **Objective:** `Obj 4a + 4b`
  - **Explanation:** Managed resources use `<TYPE>.<NAME>.<ATTR>` with NO `resource.` prefix (**B**), while data sources ALWAYS start with `data.` (**C**). **A** and **D** have the prefixes inverted.
  - **Source:** [References to Named Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/references)

- **MIX-Q29: B (Partial configuration with `-backend-config=prod.tfbackend`)**
  - **Objective:** `Obj 6c`
  - **Explanation:** Partial backend configuration keeps your `.tf` files environment-agnostic by supplying backend coordinates at `terraform init` time via `-backend-config`. `locals` (**A**), multiple `backend` blocks (**C**), and `TF_BACKEND_*` (**D**) are all invalid.
  - **Source:** [Partial Backend Configuration (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend#partial-configuration)

- **MIX-Q30: B**
  - **Objective:** `Obj 4h`
  - **Explanation:** Classic Vault `data` sources pull secrets from Vault but still write those fetched values into `terraform.tfstate`. Vault `ephemeral` resources (Vault provider v5.0+, Terraform 1.10+) keep secrets out of state and plan files entirely!
  - **Source:** [Ephemeral Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data/ephemeral)

</details>

---

## Set 4 (`MIX-Q31` to `MIX-Q40`)

#### Question MIX-Q31 (`single`)
You need to generate between one and ten nested `ingress {}` blocks inside a single `cloud_firewall` resource based on a variable list of port objects. Which HCL construct is designed for this?
- A. `for_each` on the top-level `cloud_firewall` block
- B. A `dynamic "ingress"` block inside `cloud_firewall`
- C. A `templatefile()` call returning HCL blocks
- D. A `count` argument inside `ingress {}`

#### Question MIX-Q32 (`single`)
You write an `import` block for an existing managed database and run `terraform plan -generate-config-out=generated.tf`. What should you do next before running `terraform apply`?
- A. Delete the `import` block immediately before running `apply`.
- B. Review `generated.tf`, prune redundant default arguments, wire in your variable/resource references, and run `terraform plan` again to verify no unintended changes or replacements are planned.
- C. Run `terraform apply -auto-approve` immediately without opening `generated.tf`.
- D. Rename `generated.tf` to `terraform.tfstate`.

#### Question MIX-Q33 (`single`)
A pull-request CI job runs on a clean Linux runner with no cloud credentials. You want the job to reject unformatted HCL files and catch invalid resource references without writing changes back to the repository or contacting any remote backend or cloud API. Which command sequence meets all requirements?
- A. `terraform fmt -diff && terraform plan`
- B. `terraform fmt -check -recursive && terraform init -backend=false && terraform validate`
- C. `terraform validate && terraform init`
- D. `terraform fmt -recursive && terraform apply -refresh-only`

#### Question MIX-Q34 (`single`)
Why is the `local` backend unsafe for a 5-person team sharing a production infrastructure environment?
- A. The `local` backend does not support cloud providers.
- B. The `local` backend stores unencrypted state on individual machines and only performs single-host OS file locking (no shared team state or distributed locking), leading to state divergence and orphaned resources.
- C. The `local` backend cannot create `terraform.tfstate.backup` files.
- D. The `local` backend does not support `terraform plan`.

#### Question MIX-Q35 (`multi(2)`)
A company wants to connect HCP Terraform to their cloud provider without storing long-lived static access keys, AND automatically queue a run in `app-prod` whenever `network-prod` finishes a successful `apply`. Which TWO HCP Terraform features should they configure? (Select TWO)
- A. Dynamic Provider Credentials using OIDC workload identity
- B. Run Triggers on `app-prod` targeting source workspace `network-prod`
- C. CLI workspaces via `terraform workspace new app-prod`
- D. Local execution mode on both workspaces

#### Question MIX-Q36 (`single`)
You want Terraform to verify at the end of every `plan` and `apply` (and periodically via HCP Terraform Continuous Validation) that your public API endpoint returns HTTP `200`, emitting a warning without blocking deployments if the endpoint is temporarily unreachable. Which feature should you use?
- A. An input variable `validation` block
- B. A `resource` `precondition`
- C. A `resource` `postcondition`
- D. A top-level `check` block containing a scoped `data "http"` source and an `assert` block

#### Question MIX-Q37 (`single`)
A GitHub Actions job runs `terraform plan` against a configuration containing a `cloud {}` block targeting `app.terraform.io`. The job exports `TFE_TOKEN` and fails with an authentication error. What is the fix?
- A. Export `TF_TOKEN_app_terraform_io` instead (for Terraform CLI 1.2+ authentication; `TFE_TOKEN` is for the `hashicorp/tfe` provider).
- B. Pass `-token=$TFE_TOKEN` to `terraform plan`.
- C. Rename the `cloud {}` block to `provider "tfe" {}`.
- D. Set `TF_LOG=TRACE` to bypass authentication.

#### Question MIX-Q38 (`single`)
A repository contains `variable "env" { type = string; default = "dev" }`, `terraform.tfvars` (`env = "qa"`), `staging.tfvars` (`env = "staging"`), and `override.auto.tfvars` (`env = "uat"`). You export `TF_VAR_env="local"` and run `terraform plan` with no `-var` or `-var-file` flags. Which value does `var.env` take?
- A. `"local"`
- B. `"qa"`
- C. `"staging"`
- D. `"uat"`

#### Question MIX-Q39 (`single`)
Your application team currently reads network outputs from the networking team's remote state file using `data "terraform_remote_state" "network"`. Security flags this during an audit because the networking state also stores sensitive VPN pre-shared keys. What is the security issue, and what is a HashiCorp-recommended alternative?
- A. `terraform_remote_state` downloads the entire remote state snapshot under the hood (requiring full state read permissions); migrate to HCP Terraform's `tfe_outputs` data source or publish outputs explicitly to an external config store (such as Consul or a cloud parameter store).
- B. `terraform_remote_state` disables backend encryption; add `encrypt = true` to the `data` block.
- C. `terraform_remote_state` exposes child module outputs publicly; mark outputs `sensitive = true`.
- D. There is no risk because `terraform_remote_state` never downloads the full state file.

#### Question MIX-Q40 (`single`)
You provisioned a managed database resource using `password_wo = ephemeral.vault_kv_secret_v2.db.data["password"]` and `password_wo_version = 1`. A month later, you update the password stored inside Vault, run `terraform plan`, and Terraform reports `No changes`. Why, and how do you trigger rotation?
- A. Terraform does not store `password_wo` in state so it cannot diff the secret value; increment `password_wo_version` to `2` in configuration and run `terraform apply`.
- B. Write-only arguments can only be set once at creation and never rotated.
- C. Run `terraform apply -refresh-only` to pull the new Vault password into state.
- D. Remove `ephemeral` and switch back to `sensitive = true`.

<details>
<summary>Show Answers and Explanations (Set 4: MIX-Q31 to MIX-Q40)</summary>

- **MIX-Q31: B (`dynamic "ingress"`)**
  - **Objective:** `Obj 4e`
  - **Explanation:** `dynamic` blocks generate repeatable **nested blocks** inside a resource. `for_each` on the resource (**A**) would create multiple separate firewall resources, `templatefile()` (**C**) returns strings not HCL blocks, and nested blocks cannot take `count` (**D**).
  - **Source:** [Dynamic Blocks (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/dynamic-blocks)

- **MIX-Q32: B**
  - **Objective:** `Obj 7a`
  - **Explanation:** `-generate-config-out` drafts a starter `resource` block containing raw defaults and literals without dependency links. Always inspect, prune, refactor, and re-run `terraform plan` to confirm a clean import before applying (keep the `import` block until after `apply` succeeds!).
  - **Source:** [Generating Configuration During Import (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/import/generating-configuration)

- **MIX-Q33: B**
  - **Objective:** `Obj 3b + 3c + 3g`
  - **Explanation:** `fmt -check -recursive` verifies formatting without rewriting files, `init -backend=false` downloads providers without contacting a remote backend, and `validate` checks syntax/types offline. `fmt -diff` (**A**) still rewrites files unless `-write=false` or `-check` is set, `validate` before `init` (**C**) fails, and `apply -refresh-only` (**D**) requires provider credentials.
  - **Source:** [Command: fmt (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/fmt)

- **MIX-Q34: B**
  - **Objective:** `Obj 6a + 6b`
  - **Explanation:** The `local` backend writes unencrypted JSON to your own disk and only locks on a single host via OS APIs. Five engineers on separate laptops will overwrite or diverge from each other's state.
  - **Source:** [Backend Type: local (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/local)

- **MIX-Q35: A, B**
  - **Objective:** `Obj 8c + 8d`
  - **Explanation:** Dynamic Provider Credentials (**A**) replace static cloud keys with short-lived OIDC tokens, and Run Triggers (**B**) automatically queue a run in `app-prod` after a successful `apply` in `network-prod`. CLI workspaces (**C**) do not connect HCP workspaces, and Local execution mode (**D**) disables remote run triggers and OIDC dynamic runs.
  - **Source:** [Dynamic Provider Credentials](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/dynamic-provider-credentials)

- **MIX-Q36: D (`check` block with scoped `data "http"` and `assert`)**
  - **Objective:** `Obj 4g + 8c`
  - **Explanation:** `check` blocks (Terraform 1.5+) run at the end of `plan`/`apply`, support one scoped `data` source, emit non-blocking warnings on failure, and integrate directly with HCP Terraform Continuous Validation. Options **A**, **B**, and **C** all fail with hard blocking errors.
  - **Source:** [Checks (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/checks)

- **MIX-Q37: A (`TF_TOKEN_app_terraform_io`)**
  - **Objective:** `Obj 8a`
  - **Explanation:** Terraform CLI (1.2+) reads `TF_TOKEN_<hostname>` with dots converted to underscores (`TF_TOKEN_app_terraform_io`) for `cloud {}` authentication. `TFE_TOKEN` belongs to the `hashicorp/tfe` provider, not Terraform CLI.
  - **Source:** [CLI Configuration Credentials (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/config/config-file#environment-variable-credentials)

- **MIX-Q38: D (`"uat"`)**
  - **Objective:** `Obj 4c`
  - **Explanation:** `staging.tfvars` is NOT auto-loaded (arbitrary `*.tfvars` files require `-var-file`). Among auto-loaded sources, precedence is `*.auto.tfvars` (`"uat"`) > `terraform.tfvars` (`"qa"`) > `TF_VAR_*` (`"local"`) > `default` (`"dev"`).
  - **Source:** [Variable Definition Precedence (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/variables#variable-definition-precedence)

- **MIX-Q39: A**
  - **Objective:** `Obj 6c + 8b`
  - **Explanation:** `terraform_remote_state` requires read permission to the entire remote state file (which may contain unrelated secrets!). Using HCP Terraform's `tfe_outputs` data source or publishing outputs explicitly to Consul or an external config/parameter store decouples output sharing from state access.
  - **Source:** [The `terraform_remote_state` Data Source (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/remote-state-data)

- **MIX-Q40: A**
  - **Objective:** `Obj 4h`
  - **Explanation:** Because `password_wo` is never stored in state, Terraform cannot detect out-of-band Vault secret changes by itself. Bumping the non-sensitive `password_wo_version` argument (from `1` to `2`) signals Terraform to re-read the ephemeral secret and rotate the database password on the next `apply`.
  - **Source:** [Write-Only Arguments (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data/write-only)

</details>

---

**How did your practice run go?**

- **34 to 40 (85%+):** You are exam-ready. Do one calm skim of the [Exam Cheat Sheet](./09-Terraform-Exam-Cheat-Sheet.md) and review the few questions you missed.
- **28 to 33 (70% to 84%):** Solid shape. Use the `Objective` tags inside the answer keys to revisit only the specific chapters where you dropped points.
- **Under 28 (<70%):** Take a real break before retrying. Blind mixed questions are noticeably harder than chapter quizzes because your brain has to spot the topic first before picking the rule. Re-run the local labs for the objectives that tripped you up, use the [Troubleshooting Guide](./11-Terraform-Troubleshooting-Guide.md) for quick lookups, and try again tomorrow with fresh eyes.

Next up: [Terraform Troubleshooting Guide](./11-Terraform-Troubleshooting-Guide.md)
