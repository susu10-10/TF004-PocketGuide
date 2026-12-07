[← README](./README.md) | [← Previous: Objective 6](./06-Terraform-state-management.md) | [Next, Objective 8: HCP Terraform →](./08-Hcp-Terraform-1.md)

# Objective 7: Maintain infrastructure with Terraform

Creating brand-new cloud infrastructure on day one is the easy part. Real engineering starts on day two: your company hands you thirty S3 buckets someone clicked together in the AWS Console three years ago, a teammate asks what attributes Terraform thinks a database has right now, and a provider API starts throwing a cryptic `403` error at 4 p.m. on a Friday.

Objective 7 gives you the three day-two maintenance skills Terraform Associate (004) tests:

- [Objective 7a: Import existing infrastructure into your Terraform workspace](#objective-7a-import-existing-infrastructure-into-your-terraform-workspace)
- [Objective 7b: Use the CLI to inspect state](#objective-7b-use-the-cli-to-inspect-state)
- [Objective 7c: Describe when and how to use verbose logging](#objective-7c-describe-when-and-how-to-use-verbose-logging)
- [How HashiCorp Can Test This](#how-hashicorp-can-test-this)
- [Objective 7 Quiz: Maintaining Infrastructure](#objective-7-quiz-maintaining-infrastructure)
- [Quick Revision Summary](#quick-revision-summary)
- [Official References](#official-references)

---

## Objective 7a: Import existing infrastructure into your Terraform workspace

*Primary sources: [Import Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/import), [Generating Configuration (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/import/generating-configuration), [Command: import (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/import)*

### 7a.1: Brownfield Infrastructure and What Import Really Does

Most teams do not start from a blank cloud account ("greenfield"). They inherit **brownfield** resources: servers, DNS zones, and buckets that were created manually or with older scripts. Rebuilding them from scratch would cause outages and data loss.

**Importing** tells Terraform: *"This resource already exists out in the world with ID `X`. Fetch its current attributes and write it into `terraform.tfstate` under address `Y` so you manage it going forward, without destroying or recreating it."*

> **Check provider docs before trying to import!** Not every resource type implements import. Always scroll to the bottom of a resource's Terraform Registry page and check for an **`## Import`** section. For example, `hashicorp/local`'s `local_file` does **not** support import, whereas `hashicorp/random`'s `random_string` and `random_id` **do** officially support import!

### 7a.2: Configuration-Driven Import (`import` Block, Terraform 1.5+)

Starting in **Terraform 1.5**, the recommended way to import resources is the declarative **`import` block**. Unlike the CLI command, `import` blocks live in your `.tf` files, show up during `terraform plan` for peer review, and execute during `terraform apply`.

*Cloud snippet (`🧪 syntax-only` | Provider: `hashicorp/aws` | Auth: AWS credentials | Cost: none for importing an existing bucket | Cleanup: remove from state with `removed { destroy = false }` rather than `destroy` if keeping the bucket)*

```hcl
# 1. Declare the destination resource (or let -generate-config-out draft it first)
resource "aws_s3_bucket" "legacy_assets" {
  bucket = "my-company-legacy-assets"
}

# 2. Declare the import block binding the existing cloud ID to the Terraform address
import {
  to = aws_s3_bucket.legacy_assets
  id = "my-company-legacy-assets"
}
```

#### Generating Starter Configuration (`-generate-config-out`, Terraform 1.5+)

What if you are importing a massive RDS database with 40 arguments and do not want to type every argument by hand? Write **only** the `import` block (without writing the `resource` block yet) and run:

```bash
terraform plan -generate-config-out=generated.tf
```

Terraform queries the provider API for the existing resource's current settings and writes a starter `resource` block into `generated.tf`.

> **Critical rule:** Treat `generated.tf` as a **first draft**, never final production code! Terraform dumps defaults, computed values, and hardcoded literals into the generated file, and it cannot infer your variable references or dependencies. Always review, prune unnecessary defaults, refactor hardcoded values into variables/references, and confirm `terraform plan` shows a clean import (`0 to destroy`) before running `terraform apply`.

#### Bulk Imports with `for_each` (Terraform 1.7+) and Indexed Targets

- To import into a resource using `count`, target its numeric index in `to` (for example, `to = aws_instance.web[0]`).
- To import multiple instances cleanly in **Terraform 1.7+**, use **`for_each`** directly inside the `import` block:

```hcl
locals {
  legacy_instances = {
    web = "i-0123456789abcdef0"
    api = "i-0fedcba9876543210"
  }
}

import {
  for_each = local.legacy_instances
  to       = aws_instance.legacy[each.key]
  id       = each.value
}
```

- You can also import directly into a **child module** by setting `to = module.network.aws_vpc.main`.
- Once `terraform apply` finishes importing, the `import` block is idempotent (re-running `apply` does nothing), and you can cleanly delete the `import` block from your `.tf` files while Terraform continues managing the resource normally.

### 7a.3: The `terraform import` CLI Command (Supported Alternative)

Terraform's **`terraform import`** CLI command is **still supported** in Terraform 1.12 (it has **not** been removed or deprecated; the `import` block is simply the declarative, plan-integrated alternative).

```bash
# Format: terraform import <RESOURCE_ADDRESS> <PROVIDER_RESOURCE_ID>
terraform import aws_s3_bucket.legacy_assets my-company-legacy-assets
```

Unlike the `import` block, `terraform import` mutates the state file **immediately** without a `plan` preview and **never generates configuration**; you must write the matching `resource` block manually before running it.

### 7a.4: `terraform import` Command vs `import` Block

| Dimension | `terraform import` CLI Command | `import {}` Block (Terraform 1.5+) |
|---|---|---|
| **Status in Terraform 1.12** | Supported imperative CLI command | Recommended declarative configuration block |
| **Workflow integration** | Modifies state immediately (no `plan` preview) | Previewed in `terraform plan`, executed in `terraform apply` |
| **Version-controlled & PR-reviewable?** | No (one-off terminal command) | **Yes** (lives in `.tf` files, safe for CI/CD and HCP Terraform) |
| **Config generation (`-generate-config-out`)** | Not supported (must write `resource` block manually first) | **Supported** via `terraform plan -generate-config-out=file.tf` (review before applying) |
| **Multiple resources at once** | One resource per command invocation | Multiple `import` blocks or `for_each` (Terraform 1.7+) in a single run |
| **Child module target support** | Yes (`module.net.aws_vpc.main`) | Yes (`to = module.net.aws_vpc.main`) |

### 7a.5: Key Limitations of Importing

No matter which method you choose, importing has real limits:

1. **No automatic dependencies or relationships:** Importing an EC2 instance and a security group does not wire `vpc_security_group_ids = [aws_security_group.web.id]` for you; you must connect references manually.
2. **Reads current state only:** Terraform cannot know why an old resource was configured a certain way or whether it is healthy.
3. **Not all resource types support import:** Always check the provider's Registry documentation for an `Import` section.
4. **Generated config needs human cleanup:** `-generate-config-out` includes defaults and sometimes unmanageable attributes that can trigger unexpected replacements if you apply blindly.

### 7a.6: Hands-On Lab: Configuration-Driven Import with `hashicorp/random`

**Runnable example:** [`examples/07a-import-block/`](./examples/07a-import-block/) (`✅ validated (fmt+validate, Terraform 1.15.8)`, `▶️ executed locally (Terraform 1.15.8)`).

Because `hashicorp/random`'s `random_string` resource officially implements `ImportState` (documented on the Terraform Registry), we can run a **100% real, working declarative `import` block right on your laptop** with zero cloud credentials!

Inspect [`main.tf`](./examples/07a-import-block/main.tf). It imports an existing 14-character identifier (`"legacy-app-001"`) into `random_string.legacy_token`.

**Steps:**

1. Initialize and preview the import plan:
   ```bash
   cd examples/07a-import-block
   terraform init
   terraform plan
   ```
   Look at the summary line:
   `Plan: 1 to import, 0 to add, 0 to change, 0 to destroy.`
2. Execute the import:
   ```bash
   terraform apply -auto-approve
   ```
   Terraform prints `Apply complete! Resources: 1 imported, 0 added, 0 changed, 0 destroyed.` and outputs `imported_token = "legacy-app-001"`.
3. Inspect the imported resource in state:
   ```bash
   terraform state show random_string.legacy_token
   ```
4. *(Optional `-generate-config-out` drill)* Run `terraform destroy -auto-approve`, temporarily comment out the `resource "random_string" "legacy_token" { ... }` and `output` blocks (keeping ONLY the `import` block), and run `terraform plan -generate-config-out=generated.tf`. Open `generated.tf` to see how Terraform drafts the resource block automatically! Delete `generated.tf`, restore `main.tf`, and clean up with `terraform destroy -auto-approve`.

### 7a.7: Mini-Quiz: Importing Existing Infrastructure

#### Question O7-MQ01 (`7a` | `true-false`)
True or False: Running the CLI command `terraform import aws_instance.web i-12345` automatically generates the matching `resource "aws_instance" "web"` block in your `.tf` files.

#### Question O7-MQ02 (`7a` | `single`)
Inside an `import` block, what does the `id` argument specify?
- A. The Terraform resource address (`aws_instance.web`)
- B. The local name of the resource block in HCL
- C. The cloud or provider's unique identifier for the existing resource
- D. The state file's `serial` number

#### Question O7-MQ03 (`7a` | `multi(2)`)
Which TWO statements accurately describe limitations of importing resources in Terraform? (Select TWO)
- A. Importing cannot target resources configured with `for_each`.
- B. Importing does not automatically discover and write dependency relationships between resources.
- C. Importing cannot bring resources created manually in a cloud console under Terraform management.
- D. Not every provider resource type supports import.

<details>
<summary>Show Answers (7a Mini-Quiz)</summary>

- **O7-MQ01: False**
  - **Explanation:** The `terraform import` CLI command only writes the resource into `terraform.tfstate`; it never writes `.tf` configuration for you. To generate starter configuration automatically, use a declarative `import` block (1.5+) with `terraform plan -generate-config-out=file.tf` (and remember to review the generated file).
  - **Source:** [Command: import (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/import)

- **O7-MQ02: C (The provider's unique identifier for the existing resource)**
  - **Explanation:** In an `import` block, `id` is the real-world identifier the provider expects (like `i-12345` for an EC2 instance or the bucket name for S3), while `to` is the Terraform resource address (**A**).
  - **Source:** [Import Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/import)

- **O7-MQ03: B, D**
  - **Explanation:** Importing never automatically wires up references/dependencies between resources (**B**), and some provider resources do not implement `ImportState` at all (**D**). You *can* import into `for_each` instances (**A** is false), and bringing manually created console resources under management (**C**) is literally the main purpose of import!
  - **Source:** [Import Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/import)

</details>

---

## Objective 7b: Use the CLI to inspect state

*Primary sources: [Command: state (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state), [Command: show (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/show), [JSON Output Format (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/json-format)*

When you need to answer *"what is Terraform tracking right now, and what exact attributes did AWS return?"*, never dig through remote storage buckets manually. Use Terraform's built-in state inspection CLI commands.

*(For mutating state commands like `state mv`/`state rm`/`state push` and declarative `moved` [1.1+] and `removed` [1.7+] refactoring blocks, see [Objective 6d](./06-Terraform-state-management.md#objective-6d-manage-resource-drift-and-terraform-state).)*

### 7b.1: Core State Inspection Commands

1. **`terraform state list [address_filter]`**
   - Lists every resource address currently tracked in state (including `count`/`for_each` indices, child module prefixes like `module.vpc.aws_subnet.public[0]`, and cached `data.*` sources).
   - Supports filtering: `terraform state list module.vpc` or `terraform state list aws_instance.web`.
2. **`terraform state show <RESOURCE_ADDRESS>`**
   - Prints every attribute recorded in state for a **single** managed resource or cached data source (for example, `terraform state show local_file.log` or `terraform state show data.aws_ami.ubuntu`).
   - Great for verifying imported attributes or debugging why a plan sees a diff.
3. **`terraform show` and `terraform show -json`**
   - Without a file argument, `terraform show` renders the **entire current state** in human-readable form. Pass a saved plan file (`terraform show tfplan`) to inspect a binary execution plan instead.
   - Adding **`-json`** outputs a **documented, versioned JSON schema** (carrying a `format_version` field, such as `"1.0"`) explicitly intended for external tooling, policy checks, and CI scripts:
     ```bash
     terraform show -json | jq -r '.values.root_module.resources[] | select(.type=="aws_s3_bucket") | .values.bucket'
     ```
   - *(Exam contrast: `terraform show -json` IS a documented, versioned machine-readable format for external tools. By contrast, `TF_LOG=JSON` in Objective 7c is an unstable internal debug-log format!)*
4. **`terraform state pull` and `terraform state push`**
   - `terraform state pull` downloads the raw remote state JSON to stdout (handy for taking a backup before risky maintenance: `terraform state pull > backup.tfstate`).
   - `terraform state push <file>` overwrites remote state. It refuses to overwrite if `lineage` does not match or `serial` is not newer, unless you dangerously bypass those checks with `-force`.

### 7b.2: Safe CI Plan-Check Pattern (`-detailed-exitcode`)

In CI/CD drift-detection jobs, `terraform plan -detailed-exitcode` returns `0` (no changes), `1` (error), or `2` (changes detected). Notice a classic Bash pitfall: if you use `|| PLAN_EXIT=$?` without initializing `PLAN_EXIT=0` first, an exit code of `0` leaves `PLAN_EXIT` empty and crashes `[ "$PLAN_EXIT" -eq 2 ]`! Always initialize `PLAN_EXIT=0` first:

```bash
PLAN_EXIT=0
terraform plan -detailed-exitcode -out=tfplan || PLAN_EXIT=$?

if [ "$PLAN_EXIT" -eq 2 ]; then
  echo "Changes or drift detected."
elif [ "$PLAN_EXIT" -ne 0 ]; then
  echo "Terraform plan failed with exit code $PLAN_EXIT."
  exit "$PLAN_EXIT"
fi
```

### 7b.3: Hands-On Lab: Inspecting State with the CLI

**Runnable example:** [`examples/07b-state-inspection/`](./examples/07b-state-inspection/) (`✅ validated (fmt+validate, Terraform 1.15.8)`, `▶️ executed locally (Terraform 1.15.8)`).

Inspect [`main.tf`](./examples/07b-state-inspection/main.tf) and run each inspection command:

```bash
cd examples/07b-state-inspection
terraform init
terraform apply -auto-approve

terraform state list
terraform state show random_pet.demo
terraform state show local_file.log
terraform show
terraform show -json | head -n 20
terraform state pull > state-backup.json
```

When finished, remove `state-backup.json` and run `terraform destroy -auto-approve`.

### 7b.4: Mini-Quiz: Inspecting State via CLI

#### Question O7-MQ04 (`7b` | `true-false`)
True or False: `terraform state list` displays only managed `resource` blocks and never displays `data` sources.

#### Question O7-MQ05 (`7b` | `single`)
Which command displays all recorded attributes for a single specific resource in Terraform state?
- A. `terraform plan`
- B. `terraform state list`
- C. `terraform state show`
- D. `terraform output`

#### Question O7-MQ06 (`7b` | `true-false`)
True or False: `terraform state push` unconditionally overwrites the remote state file with zero safety checks by default.

<details>
<summary>Show Answers (7b Mini-Quiz)</summary>

- **O7-MQ04: False**
  - **Explanation:** `terraform state list` displays every managed resource AND any cached `data` source stored in state (prefixed with `data.`).
  - **Source:** [Command: state list (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state/list)

- **O7-MQ05: C (`terraform state show`)**
  - **Explanation:** `terraform state show <address>` prints all attributes of one specific resource from state. `state list` (**B**) prints addresses only, `plan` (**A**) computes diffs, and `output` (**D**) prints root outputs only.
  - **Source:** [Command: state show (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state/show)

- **O7-MQ06: False**
  - **Explanation:** By default, `terraform state push` checks `lineage` and `serial` and refuses to overwrite if the ancestry differs or the pushed state is older than remote state (bypassing those guards requires `-force`).
  - **Source:** [Command: state push (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state/push)

</details>

---

## Objective 7c: Describe when and how to use verbose logging

*Primary sources: [Debugging Terraform (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/debugging), [Troubleshooting Workflow](https://developer.hashicorp.com/terraform/tutorials/configuration-language/troubleshooting-workflow)*

Sometimes a provider returns a vague error like `400 Bad Request` or a plan proposes an unexpected replacement and you need to see the exact internal graph walk or HTTP call behind the scenes. Terraform controls diagnostic logging entirely through **environment variables**.

### 7c.1: The Four Official Logging Environment Variables

| Environment Variable | What It Controls | Example |
|---|---|---|
| **`TF_LOG`** | Sets the global log verbosity for **both** Terraform Core and all provider plugins | `export TF_LOG=TRACE` |
| **`TF_LOG_CORE`** | Sets log verbosity for **Terraform Core only** (graph building, state handling, planning), keeping providers quiet | `export TF_LOG_CORE=DEBUG` |
| **`TF_LOG_PROVIDER`** | Sets log verbosity for **all provider plugins only** (API calls, SDK internals), keeping Core quiet | `export TF_LOG_PROVIDER=TRACE` |
| **`TF_LOG_PATH`** | Redirects logs to a file instead of printing to `stderr` (creates or appends). **Must be paired with a log-level variable (`TF_LOG`, `TF_LOG_CORE`, or `TF_LOG_PROVIDER`) or nothing is written!** | `export TF_LOG_PATH=./terraform.log` |

### 7c.2: Valid Log Levels (Most Verbose -> Least Verbose)

Memorize these exact **5** log levels in order from loudest to quietest:

1. **`TRACE`** (most verbose): Every internal graph step, gRPC call, and provider HTTP detail. **Recommended level for GitHub bug reports.**
2. **`DEBUG`**: Detailed operational trace useful for day-to-day troubleshooting.
3. **`INFO`**: High-level lifecycle progress messages.
4. **`WARN`**: Non-fatal warnings (good conservative choice if you log routine CI runs).
5. **`ERROR`**: Only fatal errors that stop execution.

*(Watch out for fake exam distractors like `VERBOSE`, `ALL`, `CRITICAL`, or `FATAL`: none of those are valid `TF_LOG` levels!)*

You can also set **`TF_LOG=JSON`** to emit JSON-formatted log lines at `TRACE` level for log parsers. **Exam note:** Unlike `terraform show -json`, the `TF_LOG=JSON` internal log format is **NOT a stable interface** and may change between Terraform releases.

### 7c.3: Critical Security Warning: Secrets in Debug Logs!

> **WARNING: Verbose logs can leak credentials and secrets!**
> Running `TF_LOG=TRACE` or `TF_LOG=DEBUG` causes provider plugins to log raw HTTP requests, headers, API tokens, and sensitive resource payloads.
> - **Never** leave `TF_LOG=TRACE` or `DEBUG` enabled permanently in production CI/CD pipelines.
> - **Always** scrub log files before attaching them to GitHub issues or support tickets.
> - If you capture verbose logs in a production environment, restrict access to the log file, delete it promptly after debugging, and **rotate any exposed credentials**.
> - Remember to run `unset TF_LOG TF_LOG_CORE TF_LOG_PROVIDER TF_LOG_PATH` in your shell once you finish troubleshooting!

### 7c.4: Hands-On Lab: Capturing and Inspecting Verbose Logs

**Runnable example:** [`examples/07c-verbose-logging/`](./examples/07c-verbose-logging/) (`✅ validated (fmt+validate, Terraform 1.15.8)`, `▶️ executed locally (Terraform 1.15.8)`).

Inspect [`main.tf`](./examples/07c-verbose-logging/main.tf) and capture a real trace log locally:

```bash
cd examples/07c-verbose-logging
terraform init

# Enable TRACE logging to a file for this single run
export TF_LOG=TRACE
export TF_LOG_PATH=apply-trace.log
terraform apply -auto-approve

# Inspect the first 25 lines and total line count
wc -l apply-trace.log
head -n 25 apply-trace.log

# Always disable logging and clean up sensitive trace files afterwards!
unset TF_LOG TF_LOG_PATH
rm -f apply-trace.log
terraform destroy -auto-approve
```

*(Try also testing `TF_LOG_PROVIDER=DEBUG` vs `TF_LOG_CORE=INFO` to see how Terraform isolates provider logs from Core logs!)*

### 7c.5: Mini-Quiz: Verbose Logging

#### Question O7-MQ07 (`7c` | `true-false`)
True or False: Setting `TF_LOG=INFO` produces more detailed diagnostic output than `TF_LOG=TRACE`.

#### Question O7-MQ08 (`7c` | `single`)
Which environment variable directs Terraform's diagnostic logs to a file instead of printing them to `stderr`?
- A. `TF_LOG_FILE`
- B. `TF_LOG_PATH`
- C. `TF_DEBUG_PATH`
- D. `TF_LOG_OUTPUT`

#### Question O7-MQ09 (`7c` | `multi(3)`)
Which THREE of the following are valid `TF_LOG` verbosity levels? (Select THREE)
- A. `TRACE`
- B. `DEBUG`
- C. `VERBOSE`
- D. `WARN`
- E. `CRITICAL`

<details>
<summary>Show Answers (7c Mini-Quiz)</summary>

- **O7-MQ07: False**
  - **Explanation:** `TRACE` is the most verbose level, followed by `DEBUG`, `INFO`, `WARN`, and `ERROR`. `INFO` is much quieter than `TRACE`.
  - **Source:** [Debugging Terraform (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/debugging)

- **O7-MQ08: B (`TF_LOG_PATH`)**
  - **Explanation:** `TF_LOG_PATH` sets the destination file path (and requires `TF_LOG`, `TF_LOG_CORE`, or `TF_LOG_PROVIDER` to also be set). The other three variable names do not exist.
  - **Source:** [Debugging Terraform (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/debugging)

- **O7-MQ09: A, B, D (`TRACE`, `DEBUG`, `WARN`)**
  - **Explanation:** The five valid `TF_LOG` levels are `TRACE`, `DEBUG`, `INFO`, `WARN`, and `ERROR`. Neither `VERBOSE` (**C**) nor `CRITICAL` (**E**) is a valid Terraform log level.
  - **Source:** [Debugging Terraform (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/debugging)

</details>

---

## How HashiCorp Can Test This

Keep these seven Objective 7 exam traps front and centre:

1. **`terraform import` is still supported (not removed), while `import` blocks (1.5+) are declarative:** Know the differences (`import` block previews in `plan`, supports `-generate-config-out`, supports `for_each` [1.7+], and executes during `apply`).
2. **`-generate-config-out` produces a starter draft:** It runs during `terraform plan` (not `apply`), requires review and cleanup, and never auto-wires resource dependencies.
3. **Not all resources can be imported:** Always check the provider's Registry `Import` docs first.
4. **`terraform state list` includes cached `data` sources** (not just managed resources), and `terraform state show` can inspect them too.
5. **`terraform show -json` vs `TF_LOG=JSON` (classic look-alike trap!):** `terraform show -json` IS a documented, versioned JSON format for external tools; `TF_LOG=JSON` is an unstable internal debug-log format.
6. **`TF_LOG_CORE` vs `TF_LOG_PROVIDER` vs `TF_LOG_PATH`:** `TF_LOG_CORE` isolates Core; `TF_LOG_PROVIDER` isolates providers; `TF_LOG_PATH` writes to a file **only when a log level is also set**; `TRACE` is the most verbose level for bug reports.
7. **Secrets in logs:** `TF_LOG=TRACE` and `DEBUG` can expose credentials and API tokens in plaintext; scrub before sharing and rotate if leaked.

---

## Objective 7 Quiz: Maintaining Infrastructure

*These are original certification-style practice questions aligned to Terraform 1.12. Record your answers for all 18 questions (`O7-Q01` to `O7-Q18`) before opening the answer key.*

#### Question O7-Q01 (`7a` | `true-false`)
True or False: When using an `import` block, passing `-generate-config-out=<FILE>` to `terraform plan` instructs Terraform to draft starter HCL resource configuration that you should review before applying.

#### Question O7-Q02 (`7a` | `single`)
You want to bring an existing EC2 instance (`i-abc123`) under Terraform management. You add a matching `resource "aws_instance" "managed"` block and an `import` block (`id = "i-abc123"`, `to = aws_instance.managed`). Which command completes the import into state?
- A. `terraform import`
- B. `terraform apply`
- C. `terraform plan -import`
- D. `terraform state push`

#### Question O7-Q03 (`7a` | `true-false`)
True or False: After `terraform apply` successfully imports a resource using an `import` block, you can safely delete the `import` block from your `.tf` files and Terraform will continue managing the resource normally.

#### Question O7-Q04 (`7b` | `single`)
Which CLI command prints the addresses of all resources currently tracked in the Terraform state file?
- A. `terraform state show`
- B. `terraform show`
- C. `terraform state list`
- D. `terraform state pull`

#### Question O7-Q05 (`7b` | `multi(3)`)
Which THREE of the following are valid `terraform state` subcommands? (Select THREE)
- A. `terraform state list`
- B. `terraform state read`
- C. `terraform state mv`
- D. `terraform state rm`
- E. `terraform state refresh`

#### Question O7-Q06 (`7b` | `true-false`)
True or False: By default, `terraform state push` overwrites the remote state file without checking `lineage` or `serial`.

#### Question O7-Q07 (`7c` | `single`)
Which `TF_LOG` verbosity level provides the most detailed diagnostic output and is recommended when filing a bug report?
- A. `INFO`
- B. `DEBUG`
- C. `TRACE`
- D. `WARN`

#### Question O7-Q08 (`7c` | `multi(2)`)
Which TWO environment variables control Terraform's built-in diagnostic logging? (Select TWO)
- A. `TF_LOG`
- B. `TF_VAR_log_level`
- C. `TF_LOG_PATH`
- D. `TF_LOG_CONSOLE`

#### Question O7-Q09 (`7b` | `true-false`)
True or False: `terraform state show` can display the recorded attributes of a `data` source if it is present in the state file.

#### Question O7-Q10 (`7a` | `single`)
You need to bring twelve existing S3 buckets under management into a single `for_each`-based resource in Terraform 1.12. What is the cleanest declarative approach?
- A. Run the `terraform import` CLI command twelve separate times.
- B. Use one `import` block with `for_each` (Terraform 1.7+) targeting `to = aws_s3_bucket.buckets[each.key]`.
- C. Open `terraform.tfstate` in a text editor and paste the twelve bucket names in manually.
- D. Run `terraform state merge`.

#### Question O7-Q11 (`7c` | `true-false`)
True or False: Setting `TF_LOG_PROVIDER=DEBUG` enables debug logging for Terraform Core while keeping provider plugin logs disabled.

#### Question O7-Q12 (`7b` | `single`)
What does `terraform state rm aws_s3_bucket.archive` do?
- A. Deletes the S3 bucket in AWS and removes it from state.
- B. Removes `aws_s3_bucket.archive` from the state file while leaving the real S3 bucket intact in AWS.
- C. Renames `aws_s3_bucket.archive` inside the state file.
- D. Moves `aws_s3_bucket.archive` into a different remote backend.

#### Question O7-Q13 (`7a` | `true-false`)
True or False: An `import` block can import an existing resource directly into a child module by setting `to = module.MODULE_NAME.RESOURCE_TYPE.NAME`.

#### Question O7-Q14 (`7a` | `multi(2)`)
Which TWO statements accurately describe limitations of Terraform's `import` block? (Select TWO)
- A. It cannot import resources originally created outside Terraform.
- B. It does not automatically detect and add dependency relationships between resources.
- C. Not all provider resource types support import.
- D. It destroys and recreates the existing resource during the import apply.

#### Question O7-Q15 (`7b` | `true-false`)
True or False: `terraform show -json` produces a documented, versioned JSON output format explicitly intended for integration with external tooling.

#### Question O7-Q16 (`7a` | `compare`)
How does the `terraform import` CLI command compare to an `import` block in Terraform 1.12?
- A. `terraform import` was removed in Terraform 1.5 and can no longer be executed.
- B. `terraform import` is still supported and mutates state immediately without a plan step, whereas `import` blocks are declarative, previewed in `plan`, and support `-generate-config-out`.
- C. `terraform import` automatically generates `.tf` files, whereas `import` blocks cannot generate configuration.
- D. `import` blocks only work in HCP Terraform and cannot be run with local Terraform CLI.

#### Question O7-Q17 (`7c` | `scenario`)
During a production outage, an engineer captures a `TF_LOG=TRACE` log file (`TF_LOG_PATH=incident.log`) to diagnose an AWS provider error. What security precaution must the team take with `incident.log`?
- A. None, because Terraform automatically masks all API tokens and secrets in `TRACE` logs.
- B. Treat the file as sensitive because `TRACE` logs can expose raw provider requests, credentials, and secret values; restrict access, scrub before sharing, and rotate any exposed credentials.
- C. Commit `incident.log` to Git alongside `.terraform.lock.hcl` for audit compliance.
- D. Convert it with `TF_LOG=JSON` so all secrets are encrypted automatically.

#### Question O7-Q18 (`7c` | `troubleshoot`)
You run `export TF_LOG_PATH=./debug.log` and execute `terraform plan`, yet `./debug.log` is never created. What is the most likely cause?
- A. `TF_LOG_PATH` only works during `terraform apply`, not `terraform plan`.
- B. You did not also set a log-level environment variable (`TF_LOG`, `TF_LOG_CORE`, or `TF_LOG_PROVIDER`).
- C. `TF_LOG_PATH` requires an S3 bucket URL rather than a local file path.
- D. Verbose logging only works when a remote backend is configured.

<details>
<summary>Show Answers and Explanations (Objective 7 Quiz)</summary>

- **O7-Q01: True**
  - **Explanation:** Running `terraform plan -generate-config-out=generated.tf` alongside an `import` block asks Terraform to write starter HCL blocks matching the existing resource's current attributes. Always review and prune the generated file before running `apply`.
  - **Source:** [Generating Configuration (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/import/generating-configuration)

- **O7-Q02: B (`terraform apply`)**
  - **Explanation:** Declarative `import` blocks are integrated directly into the standard `terraform plan` and `terraform apply` workflow. You do not call the imperative `terraform import` CLI command (**A**) when using an `import` block, and `plan -import` (**C**) does not exist.
  - **Source:** [Import Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/import)

- **O7-Q03: True**
  - **Explanation:** Once the resource is recorded in state by `apply`, the `import` block has finished its job. You can remove it to keep your code clean (or leave it temporarily since it is idempotent), and Terraform keeps managing the resource normally.
  - **Source:** [Import Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/import)

- **O7-Q04: C (`terraform state list`)**
  - **Explanation:** `terraform state list` prints every resource address tracked in state. `state show` (**A**) inspects one resource's attributes, `show` (**B**) dumps full state or a saved plan, and `state pull` (**D**) downloads raw state JSON.
  - **Source:** [Command: state list (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state/list)

- **O7-Q05: A, C, D (`state list`, `state mv`, `state rm`)**
  - **Explanation:** Valid `terraform state` subcommands include `list`, `show`, `mv`, `rm`, `pull`, `push`, and `replace-provider`. `state read` (**B**) does not exist (use `state show`), and `state refresh` (**E**) does not exist (use `terraform apply -refresh-only`).
  - **Source:** [Command: state (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state)

- **O7-Q06: False**
  - **Explanation:** `terraform state push` checks both `lineage` and `serial` by default to prevent accidentally overwriting unrelated or newer remote state (you would have to explicitly pass `-force` to override those safety guards).
  - **Source:** [Command: state push (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state/push)

- **O7-Q07: C (`TRACE`)**
  - **Explanation:** `TRACE` is the most granular log level (above `DEBUG`, `INFO`, `WARN`, and `ERROR`) and is HashiCorp's recommended level when submitting bug reports.
  - **Source:** [Debugging Terraform (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/debugging)

- **O7-Q08: A, C (`TF_LOG`, `TF_LOG_PATH`)**
  - **Explanation:** `TF_LOG` sets the global verbosity level and `TF_LOG_PATH` writes logs to a file. `TF_VAR_log_level` (**B**) sets an ordinary HCL input variable named `log_level`, and `TF_LOG_CONSOLE` (**D**) does not exist.
  - **Source:** [Debugging Terraform (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/debugging)

- **O7-Q09: True**
  - **Explanation:** If a data source is cached in the state file, `terraform state show data.<TYPE>.<NAME>` displays its attributes just like a managed resource.
  - **Source:** [Command: state show (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state/show)

- **O7-Q10: B (One `import` block with `for_each` targeting `aws_s3_bucket.buckets[each.key]`)**
  - **Explanation:** Terraform 1.7+ supports `for_each` directly inside `import` blocks, letting you preview and bulk-import all twelve buckets in a single reviewable `plan` and `apply`. Running `terraform import` twelve times (**A**) is slow and unreviewable, hand-editing state (**C**) is dangerous, and `state merge` (**D**) does not exist.
  - **Source:** [Import Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/import)

- **O7-Q11: False**
  - **Explanation:** It is the exact opposite: `TF_LOG_PROVIDER` logs **provider plugins only**, whereas `TF_LOG_CORE` logs **Terraform Core only**.
  - **Source:** [Debugging Terraform (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/debugging)

- **O7-Q12: B (Removes from state while leaving the real S3 bucket intact)**
  - **Explanation:** `terraform state rm` forgets the resource from Terraform state without destroying the underlying cloud infrastructure.
  - **Source:** [Command: state rm (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state/rm)

- **O7-Q13: True**
  - **Explanation:** Setting `to = module.<MODULE_NAME>.<RESOURCE_TYPE>.<NAME>` imports the existing resource directly into the child module's resource address in state.
  - **Source:** [Import Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/import)

- **O7-Q14: B, C**
  - **Explanation:** `import` blocks do not automatically detect/create dependencies (**B**), and not all provider resource types implement import (**C**). Importing *is* specifically for resources created outside Terraform (**A** is false) and brings them into state without destroying them (**D** is false).
  - **Source:** [Import Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/import)

- **O7-Q15: True**
  - **Explanation:** `terraform show -json` outputs a documented, versioned JSON schema (`format_version`) explicitly designed for external tools and CI automation. Do not confuse it with `TF_LOG=JSON`, which is the **unstable** internal debug log format!
  - **Source:** [JSON Output Format (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/json-format)

- **O7-Q16: B (`terraform import` is still supported/imperative; `import` blocks are declarative with plan preview & config generation)**
  - **Explanation:** `terraform import` has NOT been removed (**A** is false), cannot generate HCL config (**C** is false), and `import` blocks work identically in local CLI and HCP Terraform (**D** is false).
  - **Source:** [Command: import (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/import)

- **O7-Q17: B (Treat `TRACE` logs as sensitive; restrict, scrub, and rotate exposed credentials)**
  - **Explanation:** `TRACE` logs can include raw provider HTTP requests, headers, tokens, and secret attributes (**A** and **D** are false, and committing logs to Git in **C** would leak credentials directly into version control).
  - **Source:** [Debugging Terraform (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/debugging)

- **O7-Q18: B (No log-level variable was set alongside `TF_LOG_PATH`)**
  - **Explanation:** Setting `TF_LOG_PATH` alone does not turn logging on; you must also set `TF_LOG`, `TF_LOG_CORE`, or `TF_LOG_PROVIDER` to a valid level (such as `DEBUG` or `TRACE`). It works on `plan` (**A**), uses local file paths (**C**), and works with any backend (**D**).
  - **Source:** [Debugging Terraform (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/debugging)

</details>

---

## Quick Revision Summary

- **Import (`7a`):** Always check the provider's Registry `## Import` section first (not all resources support import). Prefer declarative **`import` blocks** (`1.5+`, with `for_each` in `1.7+` and `terraform plan -generate-config-out=file.tf`, always reviewed before applying); **`terraform import`** remains a supported imperative CLI command. Imports never auto-wire dependencies.
- **State Inspection (`7b`):** `terraform state list` (managed resources + cached data sources), `terraform state show <addr>` (one resource's attributes), `terraform show` (full state or saved plan), `terraform show -json` (documented, versioned JSON format for external tooling), `terraform state pull` (backup remote state), `terraform state push` (dangerous; validates `lineage`/`serial` unless `-force`).
- **Verbose Logging (`7c`):** Official env vars: `TF_LOG`, `TF_LOG_CORE`, `TF_LOG_PROVIDER`, `TF_LOG_PATH` (requires a log level to write!). Valid levels: `TRACE` (bug reports) > `DEBUG` > `INFO` > `WARN` > `ERROR`. `TF_LOG=JSON` is unstable. **Always treat verbose logs as sensitive and `unset` variables when done.**

---

## Official References

- [Import Overview (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/import)
- [Generating Configuration During Import (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/import/generating-configuration)
- [Command: import (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/import)
- [Command: state (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state)
- [Command: show (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/show)
- [JSON Output Format (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/json-format)
- [Debugging Terraform (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/debugging)

---

> **Checkpoint before you move on:** You just unlocked Terraform's day-two superpower kit: adopting mysterious legacy infrastructure without breaking it, X-raying state safely from the CLI, and turning on `TF_LOG=TRACE` (and remembering to turn it *off* before your log file fills up your hard drive and leaks your API key!). Only **one** objective stands between you and the finish line.
>
> **Scored under 70% on this Objective 7 quiz?** Don't let `show -json` vs `TF_LOG=JSON` or `import` block vs `terraform import` rattle you! Those look-alike details trip up experienced engineers all the time, and even I had to check the docs twice to keep `TF_LOG_CORE` vs `TF_LOG_PROVIDER` straight on my first pass. Take a quick breather, run [`examples/07a-import-block/`](./examples/07a-import-block/) and [`examples/07c-verbose-logging/`](./examples/07c-verbose-logging/) once more, and watch it all click before tackling Objective 8.

Next up: [Objective 8: HCP Terraform](./08-Hcp-Terraform-1.md)
