[← README](./README.md) | [← Previous: Troubleshooting Guide](./11-Terraform-Troubleshooting-Guide.md) | [Next: CLI Appendix →](./CLI-Appendix.md)

# Terraform Hands-On Labs Workbook (`examples/` Index)

This workbook is a progressive, lab-by-lab index over all **25 runnable local-first labs** in [`examples/`](./examples/README.md). Every lab below pins `required_version = ">= 1.12.0"`, uses local providers (`hashicorp/local`, `hashicorp/random`, `terraform_data`) with **zero cloud credentials or billing**, and carries both `✅ validated (fmt+validate, Terraform 1.15.8)` and `▶️ executed locally (Terraform 1.15.8)` verification status.

> **Prerequisites for all 25 local labs:** Terraform CLI `>= 1.12.0` installed locally and internet access on first `terraform init` to download `hashicorp/local` (`~> 2.5`) and `hashicorp/random` (`~> 3.6` or `>= 3.7.0` for Lab `04h`). Always run `terraform destroy -auto-approve` when finished with a lab!

---

## Objective 1: Infrastructure as Code with Terraform

### Lab 01: Declarative Local File (`examples/01-iac-local-file/`)

- **Objective:** `1a` to `1c` ([Chapter 1](./01-Infrastructure-as-Code-with-Terraform.md)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/01-iac-local-file/main.tf)
- **Commands:** `cd examples/01-iac-local-file && terraform init && terraform plan && terraform apply -auto-approve`
- **Expected output:** Creates `lesson_1.txt` (`Plan: 1 to add, 0 to change, 0 to destroy`), prints `file_path` output.
- **Verification:** Run `cat lesson_1.txt`, `terraform show -json`, and re-run `terraform plan` to confirm `No changes` (idempotency).
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** Declarative IaC, idempotency, drift detection, `terraform show -json` (current state).

---

## Objective 2: Terraform Fundamentals

### Lab 02a: Provider Versioning & Lock File (`examples/02-provider-versioning/`)

- **Objective:** `2a` ([Chapter 2](./02-Terraform-fundamentals.md#objective-2a-install-and-version-terraform-providers)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/02-provider-versioning/main.tf)
- **Commands:** `cd examples/02-provider-versioning && terraform init && terraform providers && terraform apply -auto-approve`
- **Expected output:** Installs `hashicorp/random`, generates `.terraform.lock.hcl`, creates a `random_pet` ID.
- **Verification:** Inspect `.terraform.lock.hcl` to verify pinned version and SHA256 hashes; test `terraform init -upgrade`.
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** `required_providers`, pessimistic constraint `~>`, `.terraform.lock.hcl`, `init -upgrade`.

### Lab 02b: Provider Aliases (`examples/02-provider-aliases/`)

- **Objective:** `2b` ([Chapter 2](./02-Terraform-fundamentals.md#objective-2b-describe-how-terraform-uses-providers)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/02-provider-aliases/main.tf)
- **Commands:** `cd examples/02-provider-aliases && terraform init && terraform apply -auto-approve`
- **Expected output:** Creates two local files using default and aliased `local` provider configurations.
- **Verification:** Check both generated files and `terraform state show` provider addresses.
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** Multiple provider configurations, `alias`, `provider = <type>.<alias>` meta-argument.

### Lab 02c: Multiple Providers Together (`examples/02-multi-provider/`)

- **Objective:** `2c` ([Chapter 2](./02-Terraform-fundamentals.md#objective-2c-write-terraform-configuration-using-multiple-providers)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/02-multi-provider/main.tf)
- **Commands:** `cd examples/02-multi-provider && terraform init && terraform apply -auto-approve`
- **Expected output:** Combines `hashicorp/random` (`random_pet`, `random_id`) and `hashicorp/local` (`local_file`) in one graph.
- **Verification:** Inspect generated file content containing the random pet and hex ID.
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** Multi-provider configs, cross-provider attribute references, implicit dependencies.

### Lab 02d: State Autopsy (`examples/02-state-autopsy/`)

- **Objective:** `2d` ([Chapter 2](./02-Terraform-fundamentals.md#objective-2d-explain-how-terraform-uses-and-manages-state)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/02-state-autopsy/main.tf)
- **Commands:** `cd examples/02-state-autopsy && terraform init && terraform apply -auto-approve`
- **Expected output:** Writes `terraform.tfstate` containing `serial`, `lineage`, `resources`, and `outputs`.
- **Verification:** Inspect `terraform.tfstate` JSON fields (`serial`, `lineage`, `dependencies`) and `terraform state list`.
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** State JSON anatomy, `serial` vs `lineage`, resource-to-real-world mapping.

---

## Objective 3: Core Terraform Workflow

### Lab 03a: Full Core Workflow (`examples/03-core-workflow/`)

- **Objective:** `3a`, `3d`, `3e`, `3f` ([Chapter 3](./03-Core-Terraform-workflow.md)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/03-core-workflow/main.tf)
- **Commands:** `cd examples/03-core-workflow && terraform init && terraform plan -out=tfplan && terraform apply tfplan`
- **Expected output:** Saves binary plan `tfplan`, applies exact planned changes, prints outputs.
- **Verification:** Test `terraform show tfplan`, `terraform plan -refresh-only`, and `terraform apply -replace=...`.
- **Cleanup:** `terraform destroy -auto-approve && rm -f tfplan`
- **Concepts:** `init` -> `plan -out` -> `apply` -> `destroy`, saved plans, `-refresh-only`, `-replace`.

### Lab 03b: Init & Upgrade (`examples/03-init-upgrade/`)

- **Objective:** `3b` ([Chapter 3](./03-Core-Terraform-workflow.md#objective-3b-initialize-a-terraform-working-directory-terraform-init)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/03-init-upgrade/main.tf)
- **Commands:** `cd examples/03-init-upgrade && terraform init && terraform init -upgrade && terraform apply -auto-approve`
- **Expected output:** Populates `.terraform/` and `.terraform.lock.hcl`; updates provider selections within constraints on `-upgrade`.
- **Verification:** Compare `.terraform.lock.hcl` before and after constraint widening + `init -upgrade`.
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** Working directory initialization, lock file updates, `terraform init -upgrade`.

### Lab 03c: Validate & Format (`examples/03-validate-fmt/`)

- **Objective:** `3c`, `3g` ([Chapter 3](./03-Core-Terraform-workflow.md#objective-3c-validate-a-terraform-configuration-terraform-validate)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/03-validate-fmt/main.tf)
- **Commands:** `cd examples/03-validate-fmt && terraform init -backend=false && terraform fmt -check && terraform validate`
- **Expected output:** `fmt -check` exits `0`; `validate` prints `Success! The configuration is valid.`
- **Verification:** Temporarily misalign `=` signs and test `terraform fmt -diff -write=false` vs `terraform fmt`.
- **Cleanup:** No resources applied (or `terraform destroy -auto-approve` if applied).
- **Concepts:** `init` vs `validate`, `fmt -check`, `fmt -diff -write=false`, CI pre-merge gates.

---

## Objective 4: Terraform Configuration (Parts 1 & 2)

### Lab 04a: Resource vs Data Block (`examples/04a-resource-vs-data/`)

- **Objective:** `4a` ([Ch4 Part 1](./04-Terraform-configuration-part-1.md#objective-4a-use-and-differentiate-resource-and-data-blocks)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/04a-resource-vs-data/main.tf)
- **Commands:** `cd examples/04a-resource-vs-data && terraform init && terraform apply -auto-approve`
- **Expected output:** Creates `local_file`, reads it back via `data "local_file"`, outputs `file_content = "Hello, Terraform!"`.
- **Verification:** Check `terraform state list` showing both managed resource and `data.` source.
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** `resource` CRUD lifecycle vs read-only `data` block, `TYPE.NAME` vs `data.TYPE.NAME`.

### Lab 04b: References & Implicit Dependencies (`examples/04b-references-deps/`)

- **Objective:** `4b` ([Ch4 Part 1](./04-Terraform-configuration-part-1.md#objective-4b-refer-to-resource-attributes-and-create-cross-resource-references)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/04b-references-deps/main.tf)
- **Commands:** `cd examples/04b-references-deps && terraform init && terraform apply -auto-approve`
- **Expected output:** Applies 4 resources in implicit dependency order using `locals`, `count`, and splat `[*]`.
- **Verification:** Inspect outputs and `terraform graph`.
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** Cross-resource references, `locals`, splat `[*]`, implicit graph ordering.

### Lab 04c: Variables, Precedence & Sensitive Outputs (`examples/04c-variables-outputs/`)

- **Objective:** `4c` ([Ch4 Part 1](./04-Terraform-configuration-part-1.md#objective-4c-use-variables-and-outputs)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`variables.tf`](./examples/04c-variables-outputs/variables.tf), [`main.tf`](./examples/04c-variables-outputs/main.tf)
- **Commands:** `cd examples/04c-variables-outputs && terraform init && terraform apply -auto-approve`
- **Expected output:** Outputs `file_content = <sensitive>`; override defaults using `TF_VAR_*` and `-var`.
- **Verification:** Compare `terraform output` (redacted) vs `terraform output -raw file_content` (plain text).
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** Variable precedence, auto-loaded `.tfvars` rules, `sensitive = true` outputs.

### Lab 04d: Complex Types (`examples/04d-complex-types/`)

- **Objective:** `4d` ([Ch4 Part 1](./04-Terraform-configuration-part-1.md#objective-4d-understand-and-use-complex-types)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`variables.tf`](./examples/04d-complex-types/variables.tf), [`main.tf`](./examples/04d-complex-types/main.tf)
- **Commands:** `cd examples/04d-complex-types && terraform init && terraform apply -auto-approve`
- **Expected output:** Validates `list(object({...}))` with `optional()` attributes; outputs `first_server_name = "web"`.
- **Verification:** Test invalid type overrides with `-var` to see Terraform type validation errors.
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** `list`, `set`, `map`, `tuple`, `object`, `optional()` (`1.3+`), type conversion.

### Lab 04e: Expressions, `for_each`, and `templatefile()` (`examples/04e-expressions-functions/`)

- **Objective:** `4e` ([Ch4 Part 2](./04-Terraform-configuration-part-2.md#objective-4e-write-dynamic-configuration-using-expressions-and-functions)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`variables.tf`](./examples/04e-expressions-functions/variables.tf), [`template.tpl`](./examples/04e-expressions-functions/template.tpl), [`main.tf`](./examples/04e-expressions-functions/main.tf)
- **Commands:** `cd examples/04e-expressions-functions && terraform init && terraform apply -auto-approve`
- **Expected output:** Creates 3 `for_each` server cards (`web`, `db`, `cache`) plus rendered `report.txt`; prints filtered `large_servers = ["db"]` and `merged_tags`.
- **Verification:** Run `cat report.txt`, `terraform plan -var="environment=prod"`, and experiment in `terraform console`.
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** Conditionals, `for` + `if`, `for_each`, `values()[*]`, `merge()`, `templatefile()`, directives.

### Lab 04f: Dependencies & Lifecycle Rules (`examples/04f-dependencies-lifecycle/`)

- **Objective:** `4f` ([Ch4 Part 2](./04-Terraform-configuration-part-2.md#objective-4f-define-resource-dependencies-in-configuration)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/04f-dependencies-lifecycle/main.tf)
- **Commands:** `cd examples/04f-dependencies-lifecycle && terraform init && terraform apply -auto-approve`
- **Expected output:** Applies `random_pet.first` -> `random_pet.second` (`depends_on`) -> `local_file.config` (implicit).
- **Verification:** Change `first.length = 2` (proves `depends_on` does NOT replace `second`); change `terraform_data.release_trigger.input = "v2"` (proves `replace_triggered_by` forces replacement); test uncommenting `prevent_destroy = true`.
- **Cleanup:** Re-comment `prevent_destroy` if toggled, then `terraform destroy -auto-approve`
- **Concepts:** Implicit deps vs `depends_on`, `create_before_destroy`, `ignore_changes`, `replace_triggered_by` (`1.2+`), `terraform_data` (`1.4+`), `prevent_destroy`.

### Lab 04g: Custom Conditions & `check` Blocks (`examples/04g-custom-conditions/`)

- **Objective:** `4g` ([Ch4 Part 2](./04-Terraform-configuration-part-2.md#objective-4g-validate-configuration-using-custom-conditions)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`variables.tf`](./examples/04g-custom-conditions/variables.tf), [`main.tf`](./examples/04g-custom-conditions/main.tf)
- **Commands:** `cd examples/04g-custom-conditions && terraform init && terraform apply -auto-approve`
- **Expected output:** Passes variable `validation`, resource `precondition`/`postcondition`, output `precondition`, and `check` block `assert`.
- **Verification:** Test failures with `terraform plan -var="file_name=BAD.txt"` (validation error), `-var="file_name=reserved.txt"` (precondition error), and `printf "short" > good.txt && terraform plan -refresh-only` (non-blocking `check` warning).
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** Variable `validation`, `precondition`, `postcondition`, `check` block (`1.5+`) with scoped `data` source.

### Lab 04h: Proving `sensitive` vs `ephemeral` in State (`examples/04h-sensitive-ephemeral/`)

- **Objective:** `4h` ([Ch4 Part 2](./04-Terraform-configuration-part-2.md#objective-4h-understand-best-practices-for-managing-sensitive-data-including-secrets-management-with-vault)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`variables.tf`](./examples/04h-sensitive-ephemeral/variables.tf), [`main.tf`](./examples/04h-sensitive-ephemeral/main.tf), [`modules/token_helper/main.tf`](./examples/04h-sensitive-ephemeral/modules/token_helper/main.tf)
- **Commands:** `cd examples/04h-sensitive-ephemeral && terraform init && terraform apply -auto-approve`
- **Expected output:** Logs `ephemeral.random_password.session_key: Opening...` / `Closing...`; redacts `sensitive_file_content = <sensitive>`.
- **Verification:** `grep "DemoOnly-VisibleInState123" terraform.tfstate` matches (proving `sensitive` IS in state!), while `grep "DemoOnly-NeverInState456\|session_key" terraform.tfstate` returns nothing (proving ephemeral values stay out of state!).
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** `sensitive = true` vs `ephemeral = true`, `ephemeral` resource (`1.10+`, `hashicorp/random >= 3.7.0`), implicitly ephemeral `locals`, child-module ephemeral outputs.

---

## Objective 5: Terraform Modules

### Lab 05a: Sourcing a Local Module (`examples/05a-local-module/`)

- **Objective:** `5a` ([Chapter 5](./05-Terraform-modules.md#objective-5a-explain-how-terraform-sources-modules)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/05a-local-module/main.tf), [`modules/greeting/`](./examples/05a-local-module/modules/greeting/main.tf) (`main.tf`, `variables.tf`, `outputs.tf`)
- **Commands:** `cd examples/05a-local-module && terraform init && terraform apply -auto-approve`
- **Expected output:** Creates `modules/greeting/greeting.txt` containing `Welcome, Terraform Student!` and prints `greeting_file_path`.
- **Verification:** Edit `modules/greeting/main.tf` and run `terraform plan` without re-running `init`.
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** Local module sourcing (`./`), standard module layout, `${path.module}`, root re-export of child outputs.

### Lab 05b: Sibling Isolation & Parent Routing (`examples/05b-module-variable-scope/`)

- **Objective:** `5b` ([Chapter 5](./05-Terraform-modules.md#objective-5b-describe-variable-scope-within-modules)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/05b-module-variable-scope/main.tf), `modules/producer/`, `modules/consumer/`
- **Commands:** `cd examples/05b-module-variable-scope && terraform init && terraform apply -auto-approve`
- **Expected output:** Routes `module.producer.pet_name` through root into `module.consumer`, printing `generated_record_path` (while hiding un-re-exported `pet_name`).
- **Verification:** Confirm `modules/consumer/<pet-name>.txt` exists on disk.
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** Module namespace encapsulation, parent-routed sibling outputs, silent child outputs.

### Lab 05c: Multi-Instance Module with `for_each` (`examples/05c-module-for-each/`)

- **Objective:** `5c` ([Chapter 5](./05-Terraform-modules.md#objective-5c-use-modules-in-configuration)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/05c-module-for-each/main.tf), [`modules/named_file/`](./examples/05c-module-for-each/modules/named_file/main.tf) (`variables.tf`, `main.tf`, `outputs.tf`)
- **Commands:** `cd examples/05c-module-for-each && terraform init && terraform apply -auto-approve`
- **Expected output:** Stamps out `module.documents["alpha"]`, `["beta"]`, `["gamma"]` and outputs map `created_files`.
- **Verification:** Confirm outputs read `m.file_path` (via child `outputs.tf`, never internal resources).
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** `for_each` on `module` blocks, iterating module outputs with `for`, child encapsulation.

---

## Objective 6: Terraform State Management

### Lab 06a: Local State Secrets & `.backup` Behaviour (`examples/06a-local-state-secrets/`)

- **Objective:** `6a` ([Chapter 6](./06-Terraform-state-management.md#objective-6a-describe-the-local-backend)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/06a-local-state-secrets/main.tf)
- **Commands:** `cd examples/06a-local-state-secrets && terraform init && terraform apply -auto-approve`
- **Expected output:** Redacts `generated_password = <sensitive>` in CLI; writes plaintext `"result"` into `terraform.tfstate` with no `.backup` on first apply.
- **Verification:** `grep '"result":' terraform.tfstate` and `ls -la terraform.tfstate*`.
- **Cleanup:** `terraform destroy -auto-approve`
- **Concepts:** Local backend, plaintext state secrets, `serial`/`lineage`, `.backup` timing.

### Lab 06c: Local State Migration Simulation (`examples/06c-backend-migration-local/`)

- **Objective:** `6c` ([Chapter 6](./06-Terraform-state-management.md#objective-6c-configure-remote-state-using-the-backend-block)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/06c-backend-migration-local/main.tf)
- **Commands:** `cd examples/06c-backend-migration-local && terraform init && terraform apply -auto-approve` (then uncomment `backend "local"` and run `terraform init -migrate-state`).
- **Expected output:** Migrates state from `./terraform.tfstate` to `./remote-state/terraform.tfstate`.
- **Verification:** Run `terraform plan` and confirm `No changes` against the new path.
- **Cleanup:** `terraform destroy -auto-approve`, re-comment `backend`, and `rm -rf remote-state/`
- **Concepts:** Backend changes, `terraform init -migrate-state` vs `-reconfigure`.

### Lab 06d: Drift Detection, `moved`, and `removed` (`examples/06d-drift-moved-removed/`)

- **Objective:** `6d` ([Chapter 6](./06-Terraform-state-management.md#objective-6d-manage-resource-drift-and-terraform-state)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/06d-drift-moved-removed/main.tf)
- **Commands:** `cd examples/06d-drift-moved-removed && terraform init && terraform apply -auto-approve`
- **Expected output:** Creates `config.txt` and `legacy-note.txt`.
- **Verification:** Delete `config.txt` and run `terraform plan -refresh-only` / `apply -refresh-only`; follow commented steps in `main.tf` to test `moved {}` (`1.1+`) and `removed { lifecycle { destroy = false } }` (`1.7+`).
- **Cleanup:** `terraform destroy -auto-approve && rm -f legacy-note.txt`
- **Concepts:** `-refresh-only` drift workflow, declarative `moved` and `removed` refactoring blocks.

---

## Objective 7: Maintain Infrastructure with Terraform

### Lab 07a: Declarative `import` Block with `random_string` (`examples/07a-import-block/`)

- **Objective:** `7a` ([Chapter 7](./07-Maintain-infrastructure-with-terraform.md#objective-7a-import-existing-infrastructure-into-your-terraform-workspace)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/07a-import-block/main.tf)
- **Commands:** `cd examples/07a-import-block && terraform init && terraform plan && terraform apply -auto-approve`
- **Expected output:** `Plan: 1 to import, 0 to add, 0 to change, 0 to destroy.` -> `Apply complete! Resources: 1 imported`, `imported_token = "legacy-app-001"`.
- **Verification:** `terraform state show random_string.legacy_token`; optionally test `terraform plan -generate-config-out=generated.tf`.
- **Cleanup:** `terraform destroy -auto-approve && rm -f generated.tf`
- **Concepts:** Configuration-driven `import` block (`1.5+`), checking Registry `## Import` support, `-generate-config-out`.

### Lab 07b: State Inspection via CLI (`examples/07b-state-inspection/`)

- **Objective:** `7b` ([Chapter 7](./07-Maintain-infrastructure-with-terraform.md#objective-7b-use-the-cli-to-inspect-state)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/07b-state-inspection/main.tf)
- **Commands:** `cd examples/07b-state-inspection && terraform init && terraform apply -auto-approve`
- **Expected output:** Creates `random_pet.demo` and `local_file.log`.
- **Verification:** Run `terraform state list`, `terraform state show random_pet.demo`, `terraform show -json` (`format_version: "1.0"`), and `terraform state pull > state-backup.json`.
- **Cleanup:** `rm -f state-backup.json && terraform destroy -auto-approve`
- **Concepts:** `state list`, `state show`, `show -json`, `state pull`.

### Lab 07c: Verbose Diagnostic Logging (`examples/07c-verbose-logging/`)

- **Objective:** `7c` ([Chapter 7](./07-Maintain-infrastructure-with-terraform.md#objective-7c-describe-when-and-how-to-use-verbose-logging)) | **Status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Files:** [`main.tf`](./examples/07c-verbose-logging/main.tf)
- **Commands:** `cd examples/07c-verbose-logging && terraform init && TF_LOG=TRACE TF_LOG_PATH=apply-trace.log terraform apply -auto-approve`
- **Expected output:** Creates `log-test.txt` and writes ~1,000+ trace lines to `apply-trace.log`.
- **Verification:** `wc -l apply-trace.log && head -n 20 apply-trace.log`; test `TF_LOG_PROVIDER=DEBUG` and `TF_LOG_CORE=INFO`.
- **Cleanup:** `unset TF_LOG TF_LOG_CORE TF_LOG_PROVIDER TF_LOG_PATH && rm -f apply-trace.log && terraform destroy -auto-approve`
- **Concepts:** `TF_LOG`, `TF_LOG_CORE`, `TF_LOG_PROVIDER`, `TF_LOG_PATH`, secrets-in-logs hygiene.

---

## Objective 8: HCP Terraform (Free-Tier Cloud Walkthroughs)

Objective 8 requires an HCP Terraform account (`app.terraform.io`, free tier available) and cannot be run offline with local providers. Follow the guided walkthroughs in [Objective 8: HCP Terraform](./08-Hcp-Terraform-1.md) covering `cloud {}` CLI login (`terraform login` / `TF_TOKEN_app_terraform_io`), Projects & Variable Sets, Run Triggers, Run Tasks, and OIDC Dynamic Provider Credentials (`🧪 syntax-only`).

Next up: [Terraform CLI Appendix](./CLI-Appendix.md) | [Return to README](./README.md)
