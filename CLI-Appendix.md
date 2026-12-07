[← README](./README.md) | [← Previous: Hands-On Labs Workbook](./12-Terraform-Hands-On-Labs.md) | [Exam Cheat Sheet →](./09-Terraform-Exam-Cheat-Sheet.md)

# Terraform CLI Appendix (v1.12 Baseline)

A fast, copy-paste reference of core `terraform` CLI commands, flags, CI/CD patterns, and safe operational habits aligned to **Terraform 1.12**.

---

## 1. Core Workflow Commands

```bash
# Initialize working directory, download providers & remote modules, configure backend
terraform init
terraform init -upgrade                 # Upgrade providers & remote modules within constraints
terraform init -migrate-state           # Migrate state when switching backends
terraform init -reconfigure             # Connect cleanly to new backend without migrating state
terraform init -backend-config=prod.s3.tfbackend

# Format & validate
terraform fmt -recursive                # Format all .tf files recursively
terraform fmt -check -recursive         # CI gate: exit non-zero if any file needs formatting (no writes)
terraform fmt -diff -write=false        # Preview formatting diffs without modifying files
terraform validate                      # Offline syntax & type check (requires init first)

# Plan, inspect & apply
terraform plan -out=tfplan              # Save binary execution plan (local/S3 backends; NOT HCP Remote mode)
terraform show tfplan                   # Human-readable view of a saved plan
terraform show -json tfplan | jq .      # Documented, versioned JSON view of a saved plan
terraform apply "tfplan"                # Apply exact saved plan without re-prompting

# Drift & targeted replacement (modern replacements for deprecated refresh/taint)
terraform plan -refresh-only            # Preview state-only updates caused by external drift
terraform apply -refresh-only           # Sync state to reality without modifying real infrastructure
terraform apply -replace="aws_instance.web"  # Force replace one resource (replaces deprecated `taint`)

# Inspect outputs, console, providers & graph
terraform output                        # Show root module outputs
terraform output -raw db_endpoint       # Raw string output for shell scripts
terraform output -json                  # JSON outputs (note: reveals sensitive outputs!)
terraform console                       # Read-only interactive expression/function evaluator
terraform providers                     # Show required providers across root and child modules
terraform graph                         # Export DOT dependency graph

# Destroy
terraform plan -destroy                 # Preview destruction safely
terraform destroy                       # Tear down all managed resources
```

---

## 2. Safe CI/CD Plan Pattern (`-detailed-exitcode`)

`terraform plan -detailed-exitcode` returns `0` (no changes), `1` (error), or `2` (changes/drift detected). Always initialize `PLAN_EXIT=0` first so an exit code of `0` never leaves `PLAN_EXIT` unset:

```bash
PLAN_EXIT=0
terraform plan -detailed-exitcode -out=tfplan || PLAN_EXIT=$?

if [ "$PLAN_EXIT" -eq 2 ]; then
  echo "Changes detected; plan saved to tfplan."
elif [ "$PLAN_EXIT" -ne 0 ]; then
  echo "Terraform plan failed with exit code $PLAN_EXIT."
  exit "$PLAN_EXIT"
else
  echo "No infrastructure changes detected."
fi
```

---

## 3. State Inspection, Refactoring, and Recovery

```bash
# Read-only inspection
terraform state list                             # List all managed resources & cached data sources
terraform state list module.vpc                  # Filter by module or resource prefix
terraform state show module.vpc.aws_vpc.main     # Show all attributes of one resource in state
terraform show                                   # Human-readable full current state
terraform show -json > state.json                # Documented, versioned JSON state for tooling
jq -r '.values.root_module.resources[] | select(.type=="aws_s3_bucket") | .values.bucket' state.json

# Imperative state commands (prefer declarative `moved` 1.1+ and `removed` 1.7+ blocks!)
terraform state mv old.address new.address       # Rename/move in state without recreating infra
terraform state rm aws_s3_bucket.legacy_assets   # Stop tracking in state WITHOUT destroying real bucket

# Backup & emergency recovery
terraform state pull > state-backup-$(date +%F).json  # Take a backup before risky maintenance!
terraform state push state-backup.json                # Validates lineage & serial before uploading
# Avoid `terraform state push -force` unless recovering from verified data loss!
terraform force-unlock <LOCK_ID>                      # Only after confirming the crashed run is dead!
```

---

## 4. Importing Existing Infrastructure

- **Declarative `import` block (Terraform 1.5+, `for_each` in 1.7+, recommended):**
  ```bash
  terraform plan -generate-config-out=generated.tf  # Draft starter config (always review before applying!)
  terraform apply                                   # Executes import during standard apply
  ```
- **Supported CLI command (`terraform import`):**
  ```bash
  terraform import aws_s3_bucket.legacy_assets my-company-legacy-assets
  ```
  *(Still supported in Terraform 1.12; writes directly to state with no plan preview and no config generation.)*

---

## 5. CLI Workspaces, Logging, and Authentication

```bash
# CLI workspaces (alternate state files sharing one working directory)
terraform workspace list
terraform workspace new staging
terraform workspace select staging
terraform workspace show

# Diagnostic logging (always unset & scrub logs afterward; TRACE/DEBUG can expose secrets!)
export TF_LOG=TRACE                      # Global: TRACE > DEBUG > INFO > WARN > ERROR (or JSON)
export TF_LOG_CORE=DEBUG                 # Terraform Core logs only
export TF_LOG_PROVIDER=TRACE             # Provider plugin logs only
export TF_LOG_PATH=./terraform-debug.log # Requires a log-level variable to write!
unset TF_LOG TF_LOG_CORE TF_LOG_PROVIDER TF_LOG_PATH

# HCP Terraform CLI authentication
terraform login                          # Interactive browser login -> ~/.terraform.d/credentials.tfrc.json
export TF_TOKEN_app_terraform_io="..."   # CI/CD CLI token (Terraform 1.2+; NOT TFE_TOKEN!)
```

---

## 6. Deprecated Commands & Settings (Recognise and Avoid)

| Deprecated Feature | Modern Terraform 1.12 Replacement |
|---|---|
| `dynamodb_table` in `backend "s3"` | `use_lockfile = true` (S3-native locking, 1.10+) |
| `terraform refresh` | `terraform plan -refresh-only` / `terraform apply -refresh-only` |
| `terraform taint` / `untaint` | `terraform apply -replace="<ADDRESS>"` |
| `terraform state mv` (routine refactors) | Declarative `moved {}` block (1.1+) |
| `terraform state rm` (routine hand-offs) | Declarative `removed { lifecycle { destroy = false } }` block (1.7+) |

---

Next up: [Return to README](./README.md) | [Exam Cheat Sheet](./09-Terraform-Exam-Cheat-Sheet.md) | [40 Mixed Scenario Practice](./10-Terraform-Scenario-Based-Practice.md)
