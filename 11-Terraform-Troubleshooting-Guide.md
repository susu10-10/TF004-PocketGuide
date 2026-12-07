[← README](./README.md) | [← Previous: 40 Mixed Scenarios](./10-Terraform-Scenario-Based-Practice.md) | [Next: Hands-On Labs Workbook →](./12-Terraform-Hands-On-Labs.md)

# Terraform Troubleshooting Guide

A quick-lookup diagnostic index structured as **Symptom -> Likely Cause -> Command to Confirm -> Fix -> Chapter Link**. Use this page to unblock real errors fast and jump straight back to the deep-dive explanation in the main chapters.

---

## 1. Initialization, Providers & Lock File

| Symptom | Likely Cause | Command to Confirm | Fix | Deep Dive |
|---|---|---|---|---|
| `Error: Inconsistent dependency lock file` during `terraform init` | Provider version constraint in `required_providers` changed, or a new provider/platform was added after `.terraform.lock.hcl` was generated | `terraform providers` and check `.terraform.lock.hcl` | Run `terraform init -upgrade` (or `terraform providers lock` for multi-OS CI) and commit updated `.terraform.lock.hcl` | [Obj 2a](./02-Terraform-fundamentals.md#objective-2a-install-and-version-terraform-providers) |
| `Error: Missing required provider` or `Plugin reinitialization required` | Running `validate` or `plan` before `init`, or after adding a new provider or `module` block | `ls -la .terraform` | Run `terraform init` first | [Obj 3b](./03-Core-Terraform-workflow.md#objective-3b-initialize-a-terraform-working-directory-terraform-init) |
| `Error: Invalid provider configuration reference` on compound provider local name | Tried renaming resource type (e.g., `corp-aws_instance`) instead of using `provider = corp-aws` | `terraform validate` | Keep standard resource type (`aws_instance`) and set `provider = corp-aws` meta-argument | [Obj 2c](./02-Terraform-fundamentals.md#objective-2c-write-terraform-configuration-using-multiple-providers) |
| `terraform fmt -diff` modified files in CI | `-diff` still writes changes unless `-write=false` or `-check` is passed | `git status` | Use `terraform fmt -check -recursive` in CI (or `terraform fmt -diff -write=false` for read-only preview) | [Obj 3g](./03-Core-Terraform-workflow.md#objective-3g-apply-formatting-and-style-adjustments-terraform-fmt) |

---

## 2. Configuration, Variables, Types & Expressions

| Symptom | Likely Cause | Command to Confirm | Fix | Deep Dive |
|---|---|---|---|---|
| Values in `dev.tfvars` are ignored during `plan` | Only `terraform.tfvars(.json)` and `*.auto.tfvars(.json)` auto-load | `terraform plan` (check variable prompts/values) | Pass `-var-file=dev.tfvars` or rename to `dev.auto.tfvars` | [Obj 4c](./04-Terraform-configuration-part-1.md#objective-4c-use-variables-and-outputs) |
| `Error: Unsupported attribute` or `Invalid index` on `aws_instance.web[*].id` | Resource uses `for_each` (a map), not `count` (a list) | `terraform validate` | Wrap map with `values()`: `values(aws_instance.web)[*].id` or use `[for i in aws_instance.web : i.id]` | [Obj 4e](./04-Terraform-configuration-part-2.md#objective-4e-write-dynamic-configuration-using-expressions-and-functions) |
| Deleting one item from a list triggers destroy/recreate on later resources | Resource uses `count` with numeric indices (`[0]`, `[1]`, `[2]`) that shift on middle deletion | `terraform plan` (look for `-/+` across shifted indices) | Refactor from `count` to `for_each` with stable map/set keys (use `moved` blocks to migrate state cleanly) | [Obj 4e](./04-Terraform-configuration-part-2.md#objective-4e-write-dynamic-configuration-using-expressions-and-functions) |
| `Error: Invalid value for input variable` on `set(string)` index `[0]` | Sets are unordered collections and do not support numeric indexing | `terraform validate` | Use `tolist(var.my_set)[0]` or iterate with `for_each` / `for` | [Obj 4d](./04-Terraform-configuration-part-1.md#objective-4d-understand-and-use-complex-types) |

---

## 3. Dependencies, Lifecycle, Conditions & Ephemeral Secrets

| Symptom | Likely Cause | Command to Confirm | Fix | Deep Dive |
|---|---|---|---|---|
| Downstream resource is NOT replaced when upstream resource changes despite `depends_on` | `depends_on` controls execution ordering only, not replacement | `terraform plan` | Use `lifecycle { replace_triggered_by = [<managed_resource_or_attr>] }` | [Obj 4f](./04-Terraform-configuration-part-2.md#objective-4f-define-resource-dependencies-in-configuration) |
| `Error: Invalid reference in replace_triggered_by` | Referenced a `data` source, `variable`, or `local` inside `replace_triggered_by` | `terraform validate` | Reference a managed resource only (wrap variable/local triggers in a `terraform_data` resource) | [Obj 4f](./04-Terraform-configuration-part-2.md#objective-4f-define-resource-dependencies-in-configuration) |
| Failed `postcondition` leaves newly created resource running in cloud | Terraform never rolls back on failed `postcondition`; it records state and halts dependent resources | `terraform state list` | Fix the underlying config or networking issue and re-apply (or `apply -replace` if needed) | [Obj 4g](./04-Terraform-configuration-part-2.md#objective-4g-validate-configuration-using-custom-conditions) |
| `Error: Ephemeral value used in non-ephemeral context` | Passed an `ephemeral = true` variable, `ephemeral` resource, or ephemeral local into a persistent resource argument or root output | `terraform validate` | Use ephemeral values only in the 7 valid contexts (e.g., write-only `*_wo` args, `provider` blocks, child-module `ephemeral = true` outputs) | [Obj 4h](./04-Terraform-configuration-part-2.md#objective-4h-understand-best-practices-for-managing-sensitive-data-including-secrets-management-with-vault) |
| Rotated Vault secret fed into `password_wo` shows `No changes` on `plan` | Write-only arguments are not saved in state so Terraform cannot diff the secret value | `terraform plan` | Increment the companion version argument (e.g., `password_wo_version = 2`) and run `terraform apply` | [Obj 4h](./04-Terraform-configuration-part-2.md#objective-4h-understand-best-practices-for-managing-sensitive-data-including-secrets-management-with-vault) |
| Secret marked `sensitive = true` is visible in `terraform.tfstate` | `sensitive = true` redacts CLI/UI output only; it does not omit or encrypt values in state | `grep <pattern> terraform.tfstate` | Encrypt remote state with strict IAM, and switch to `ephemeral` values + write-only (`*_wo`) args + Vault ephemeral resources | [Obj 4h](./04-Terraform-configuration-part-2.md#objective-4h-understand-best-practices-for-managing-sensitive-data-including-secrets-management-with-vault) |

---

## 4. Modules, State, Backends & Drift

| Symptom | Likely Cause | Command to Confirm | Fix | Deep Dive |
|---|---|---|---|---|
| `Error: Unsupported attribute` referencing `module.x.aws_vpc.main.id` from root | Root modules cannot access internal resources inside child modules | `terraform validate` | Declare an `output` block inside the child module and reference `module.x.<output_name>` | [Obj 5b](./05-Terraform-modules.md#objective-5b-describe-variable-scope-within-modules) |
| `Error: Version constraints inside module block` on local or Git module | `version` argument is supported ONLY for Terraform Registry modules | `terraform validate` | Remove `version` for local paths; use `?ref=<tag\|sha>` in the Git `source` URL | [Obj 5d](./05-Terraform-modules.md#objective-5d-manage-module-versions) |
| `Warning: Deprecated parameter dynamodb_table` in `backend "s3"` | Terraform 1.12 deprecated S3 DynamoDB locking in favour of S3-native locking | `terraform init` / `terraform plan` | Switch to `use_lockfile = true` inside `backend "s3"` and retire the DynamoDB lock table | [Obj 6b](./06-Terraform-state-management.md#objective-6b-describe-state-locking) |
| `Error: Variables not allowed` inside `backend {}` block | Backend configuration runs before variables or locals are evaluated | `terraform init` | Use partial configuration: omit dynamic args and pass `-backend-config=env.tfbackend` | [Obj 6c](./06-Terraform-state-management.md#objective-6c-configure-remote-state-using-the-backend-block) |
| `Error acquiring the state lock` | Another `plan`/`apply` holds the lock, or a prior runner crashed mid-run | Check Lock Info (`ID`, `Who`, `Created`) in error message | Wait (or pass `-lock-timeout=5m`); **only** if confirmed dead, run `terraform force-unlock <LOCK_ID>` | [Obj 6b](./06-Terraform-state-management.md#objective-6b-describe-state-locking) |
| `errored.tfstate` appears locally after remote `apply` failure | Remote backend write failed (e.g., network drop) after resources were modified | `ls -la errored.tfstate` | Back up remote state (`terraform state pull > backup.json`), verify `errored.tfstate`, then recover with `terraform state push errored.tfstate` | [Obj 6c](./06-Terraform-state-management.md#objective-6c-configure-remote-state-using-the-backend-block) |
| `Error: Backend configuration changed` after adding `cloud {}` or `backend {}` | New backend detected while prior backend state exists | `terraform init` | Run `terraform init -migrate-state` (to copy state) or `terraform init -reconfigure` (to start fresh without copying); remove duplicate `cloud`/`backend` blocks | [Obj 6c](./06-Terraform-state-management.md#objective-6c-configure-remote-state-using-the-backend-block) |

---

## 5. Import, Logging & HCP Terraform

| Symptom | Likely Cause | Command to Confirm | Fix | Deep Dive |
|---|---|---|---|---|
| `Error: Resource Import Not Implemented` (e.g., on `local_file`) | That provider resource type does not implement `ImportState` | Check resource's Terraform Registry page for `## Import` | Only import resource types that document import support (such as `aws_s3_bucket` or `hashicorp/random`'s `random_string`) | [Obj 7a](./07-Maintain-infrastructure-with-terraform.md#objective-7a-import-existing-infrastructure-into-your-terraform-workspace) |
| `TF_LOG_PATH=./debug.log` creates no log file | `TF_LOG_PATH` alone does not activate logging without a verbosity level | `env \| grep TF_LOG` | Also export `TF_LOG=TRACE` (or `TF_LOG_CORE` / `TF_LOG_PROVIDER`); `unset` and delete/scrub logs afterward | [Obj 7c](./07-Maintain-infrastructure-with-terraform.md#objective-7c-describe-when-and-how-to-use-verbose-logging) |
| CI `bash` script fails with `[: : integer expression expected` on `PLAN_EXIT` | Used `terraform plan -detailed-exitcode \|\| PLAN_EXIT=$?` without initializing `PLAN_EXIT=0` first | Run when plan has 0 changes | Set `PLAN_EXIT=0` on the line before `terraform plan -detailed-exitcode ... \|\| PLAN_EXIT=$?` | [CLI Appendix](./CLI-Appendix.md#2-safe-cicd-plan-pattern--detailed-exitcode) |
| CLI auth fails against `app.terraform.io` even though `TFE_TOKEN` is exported | `TFE_TOKEN` is for the `hashicorp/tfe` provider, not Terraform CLI `cloud {}` | `env \| grep TF_TOKEN` | Export `TF_TOKEN_app_terraform_io` (Terraform 1.2+) or run `terraform login` | [Obj 8a](./08-Hcp-Terraform-1.md#objective-8a-use-hcp-terraform-to-create-infrastructure) |
| `Error: Saving a generated plan is currently not supported` in HCP Terraform | Ran `terraform plan -out=tfplan` against a Remote-mode HCP Terraform workspace | Check workspace Execution Mode in HCP UI | Omit `-out=tfplan` in Remote mode; use `terraform plan` (speculative) and `terraform apply` (remote run with confirmation) | [Obj 8a](./08-Hcp-Terraform-1.md#objective-8a-use-hcp-terraform-to-create-infrastructure) |
| Local `TF_VAR_*` shell variable is ignored in an HCP Terraform remote run | Local shell env vars are not transmitted automatically to HCP remote workers | Check HCP workspace Variables tab | Configure variables in the HCP Terraform workspace or a Variable Set (or pass `-var` in CLI-driven runs) | [Obj 8c](./08-Hcp-Terraform-1.md#objective-8c-describe-how-to-organize-and-use-hcp-terraform-workspaces-and-projects) |

Next up: [Terraform Hands-On Labs Workbook](./12-Terraform-Hands-On-Labs.md)
