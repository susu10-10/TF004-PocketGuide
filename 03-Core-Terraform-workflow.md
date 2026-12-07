[← README](./README.md) | [← Previous: Objective 2](./02-Terraform-fundamentals.md) | [Next: Objective 4 (Part 1): Terraform configuration →](./04-Terraform-configuration-part-1.md)

# Objective 3: Core Terraform workflow

This is the most hands-on objective in the guide and the rhythm you will use every single day with Terraform. If Objective 1 taught you *why* IaC matters and Objective 2 showed you *how* providers and state work, Objective 3 puts the keys in your hand.

Because there are seven sub-objectives here (`3a` to `3g`), take your time and run the local labs as you go. Every command in this chapter works right on your laptop with zero cloud spend.

## Learning Objectives

- [**Objective 3a:** Describe the Terraform workflow](#objective-3a-describe-the-terraform-workflow)
- [**Objective 3b:** Initialize a Terraform working directory (`terraform init`)](#objective-3b-initialize-a-terraform-working-directory-terraform-init)
- [**Objective 3c:** Validate a Terraform configuration (`terraform validate`)](#objective-3c-validate-a-terraform-configuration-terraform-validate)
- [**Objective 3d:** Generate and review an execution plan (`terraform plan`)](#objective-3d-generate-and-review-an-execution-plan-terraform-plan)
- [**Objective 3e:** Apply changes to infrastructure (`terraform apply`)](#objective-3e-apply-changes-to-infrastructure-terraform-apply)
- [**Objective 3f:** Destroy Terraform-managed infrastructure (`terraform destroy`)](#objective-3f-destroy-terraform-managed-infrastructure-terraform-destroy)
- [**Objective 3g:** Apply formatting and style adjustments (`terraform fmt`)](#objective-3g-apply-formatting-and-style-adjustments-terraform-fmt)
- [**How HashiCorp Can Test This**](#how-hashicorp-can-test-this)
- [**Objective 3 Quiz (25 Questions)**](#objective-3-quiz)
- [**Quick Revision Summary**](#quick-revision-summary)
- [**Official References**](#official-references)

---

## Objective 3a: Describe the Terraform workflow

*Sources: [Core Terraform Workflow (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x/core-workflow), [Create a Terraform Plan](https://developer.hashicorp.com/terraform/tutorials/cli/plan), [Apply Terraform Configuration](https://developer.hashicorp.com/terraform/tutorials/cli/apply)*

### 3a.1: The Core Loop (`Write -> Plan -> Apply`)

Whether you are creating one text file on your laptop or deploying 400 servers across two clouds, every Terraform change follows the same three-beat safety loop:

1. **Write:** Edit your `.tf` (or `.tf.json`) files to describe the infrastructure you want. Store them in Git so every change has a history.
2. **Plan:** Run `terraform plan`. Terraform reads your files and state, checks live resources (by default), and prints a dry-run preview showing what it *would* create, change, or delete. Nothing real is touched yet.
3. **Apply:** Run `terraform apply`. Terraform shows the plan, waits for you to type `yes`, calls the provider APIs in dependency order, and saves the updated state.

Then you go right back to **Write** for the next change. Simple, predictable, boring in the best possible way.

### 3a.2: How the Loop Scales from Solo Laptop to a Team

**Scenario:** When you are learning solo on a laptop, running `Write -> Plan -> Apply` from your terminal is peaceful. Now add four teammates editing the same project from four different laptops. Suddenly, two people edit the same file, nobody knows what is in production, and someone applies a breaking change without a second pair of eyes.

Here is how the exact same workflow adapts as your team grows:

- **Individual practitioner:** Edit `.tf` files locally, run `terraform plan` to catch mistakes, run `terraform apply`, and push `.tf` files plus `.terraform.lock.hcl` to Git.
- **Team workflow:** Work on Git feature branches, open pull requests for peer review, store state in a shared remote backend with state locking (Objective 6), and let a CI/CD pipeline run `fmt`, `validate`, and `plan` automatically before merging.
- **HCP Terraform workflow (Objective 8):** Wraps the same loop with centralized variables, a private module registry, **speculative plans** on pull requests (so reviewers see the exact infrastructure diff right inside the PR), cost estimation, Sentinel/OPA policy checks, and remote execution.

### 3a.3: Hands-On Lab: Feeling the Core Loop Locally

- **Directory:** [examples/03-core-workflow/](./examples/03-core-workflow/main.tf)
- **Validation status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`

```hcl
terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

resource "random_pet" "release" {
  length = 2
}

resource "local_file" "notes" {
  content  = "Release ${random_pet.release.id}: version 1"
  filename = "${path.module}/workflow_notes.txt"
}
```

**Try it yourself:**

1. `cd examples/03-core-workflow && terraform init`
2. Run `terraform plan` and read the `+ create` symbols for `random_pet.release` and `local_file.notes`.
3. Run `terraform apply` and type `yes`. Open `workflow_notes.txt` to see your generated release name.
4. Edit `"version 1"` to `"version 2"` in `main.tf` and run `terraform plan`. Notice `local_file.notes` shows `-/+` (destroy and recreate) because `hashicorp/local` replaces files when their content changes.
5. Run `terraform apply`, then restore `"version 1"` or run `terraform destroy` when you finish.

### 3a.4: Mini-Quiz: Core Workflow

*Original certification-style practice questions.*

**O3-MQ01** `[true-false]`
`terraform plan` is a read-only preview operation and does not modify managed infrastructure.
- A. True
- B. False

**O3-MQ02** `[single]`
Which sequence describes the core Terraform workflow?
- A. Plan -> Write -> Apply
- B. Write -> Plan -> Apply
- C. Write -> Apply -> Plan

**O3-MQ03** `[multi(2)]`
Which two practices are standard additions when moving from a solo setup to a team Terraform workflow? (**Select TWO**)
- A. Feature branches and pull request reviews in Git.
- B. A shared remote state backend with state locking.
- C. Manually editing `terraform.tfstate` to save time.
- D. Skipping `terraform plan` in CI/CD pipelines.

<details>
<summary>Show answers</summary>

- **O3-MQ01: A (True)**
  - **Why it's correct:** `plan` previews proposed actions without applying changes to real infrastructure.
  - **Why B is wrong:** Infrastructure changes happen only during `terraform apply` (or `destroy`).
- **O3-MQ02: B**
  - **Why it's correct:** You write HCL, preview with `plan`, and execute with `apply`.
  - **Why the others are wrong:** **A & C.** You cannot plan before writing or safely apply before planning.
- **O3-MQ03: A, B**
  - **Why it's correct:** Pull requests (A) and a shared locking remote backend (B) protect teams from conflicting edits and corrupted state.
  - **Why the others are wrong:** **C.** Never hand-edit state. **D.** Reviewing plans in CI is a core safety gate.

</details>

---

## Objective 3b: Initialize a Terraform working directory (`terraform init`)

*Sources: [Command: init (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/init), [Dependency Lock File (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/files/dependency-lock)*

### 3b.1: Packing Your Toolbox Before Starting Work

You just cloned a teammate's Terraform repository onto a fresh laptop and immediately run `terraform plan`. Terraform stops you with a blunt error: *"Inconsistent dependency lock file"* or *"Required plugins are not installed."*

Why? Because a fresh folder only has `.tf` text files. Before Terraform can validate or plan anything, you have to run **`terraform init`** to pack its toolbox. Running `init` is completely safe to repeat whenever you add a new provider, module, or backend; it never deletes your `.tf` files or destroys state.

Here are the four jobs `terraform init` handles:

1. **Backend setup:** Reads your `backend` or `cloud` block and connects to state storage.
2. **Module download:** Fetches any remote child modules referenced in `module` blocks into `.terraform/modules/`.
3. **Provider installation:** Downloads the provider plugins listed in `required_providers` into `.terraform/providers/`.
4. **Lock file check:** Creates `.terraform.lock.hcl` (or verifies installed providers match the existing lock file).

### 3b.2: Flags You Will Actually Use on `terraform init`

| Flag | Real-World Situation |
|---|---|
| `-upgrade` | You updated a provider or registry module constraint and want Terraform to fetch newer matching versions and refresh `.terraform.lock.hcl`. |
| `-migrate-state` | You just added an S3 backend block and want to copy your existing local state into S3. |
| `-reconfigure` | You changed backend settings and want to point to a brand-new backend *without* copying old state over. |
| `-backend-config=FILE` (or `KEY=VALUE`) | You want to reuse the same `.tf` code for dev and prod by passing the S3 bucket name at init time (because `backend` blocks cannot read `var.*`). |
| `-backend=false` | You are running `terraform validate` in a CI job that does not have cloud backend credentials yet. |
| `-input=false` | You are running in CI/CD where nobody is sitting at a keyboard to answer interactive prompts. |
| `-lock=false` | Disables state locking during migration (risky; avoid in normal workflows). |

### 3b.3: Hands-On Lab: Testing `terraform init` and `-upgrade`

- **Directory:** [examples/03-init-upgrade/](./examples/03-init-upgrade/main.tf)
- **Validation status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`

```hcl
terraform {
  required_version = ">= 1.12.0"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6.0"
    }
  }
}

resource "random_id" "token" {
  byte_length = 4
}
```

**Try it yourself:**

1. Run `cd examples/03-init-upgrade && terraform init`. Confirm both `.terraform/` and `.terraform.lock.hcl` appear.
2. Change `version` to `"~> 3.5.0"` and run `terraform init`. Watch Terraform reject the mismatch because the lock file pins `3.6.x`.
3. Run `terraform init -upgrade` to install `3.5.x` and update `.terraform.lock.hcl`.
4. Change `version` back to `"~> 3.6.0"` and run `terraform init -upgrade` to leave the lab clean.

**Common mistakes to avoid:**

- Committing `.terraform/` to Git. Always commit `.terraform.lock.hcl` and ignore `.terraform/`.
- Putting `var.bucket_name` inside `backend "s3" {}`. Backend configuration runs before Terraform parses variables; pass dynamic values via `-backend-config` instead.

### 3b.4: Mini-Quiz: `terraform init`

*Original certification-style practice questions.*

**O3-MQ04** `[true-false]`
`terraform init` installs required provider plugins and downloads remote child modules.
- A. True
- B. False

**O3-MQ05** `[single]`
Which file stores the exact selected provider versions and cryptographic checksums?
- A. `terraform.tfstate`
- B. `.terraform.lock.hcl`
- C. `backend.hcl`

**O3-MQ06** `[single | command]`
What does `terraform init -upgrade` do?
- A. Destroys and recreates all cloud resources.
- B. Queries registries for newer provider/module versions allowed by constraints and updates `.terraform.lock.hcl`.
- C. Validates syntax without downloading plugins.

<details>
<summary>Show answers</summary>

- **O3-MQ04: A (True)**
  - **Why it's correct:** Provider plugins, remote modules, backend setup, and the lock file are all initialized by `terraform init`.
  - **Why B is wrong:** Neither `plan` nor `validate` installs missing providers or modules.
- **O3-MQ05: B**
  - **Why it's correct:** `.terraform.lock.hcl` is the dependency lock file for providers.
  - **Why the others are wrong:** **A.** Stores managed resource state. **C.** A user-supplied partial backend config file.
- **O3-MQ06: B**
  - **Why it's correct:** `-upgrade` ignores prior locked selections within your version constraints and fetches newer matching releases.
  - **Why the others are wrong:** **A.** `init` never touches live infrastructure. **C.** That describes `validate` after `init`.

</details>

---

## Objective 3c: Validate a Terraform configuration (`terraform validate`)

*Sources: [Command: validate (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/validate), [Troubleshooting Workflow](https://developer.hashicorp.com/terraform/tutorials/configuration-language/troubleshooting-workflow#validate-your-configuration)*

### 3c.1: The Offline Blueprint Check

**Scenario:** You are sitting on a train with no Wi-Fi, or running a quick pull-request check in CI without AWS credentials. You accidentally typed `resource "aws_instnce" "web"` (missing the `a`) and forgot a required `ami` argument. You do not want to wait for a full cloud `plan` just to find a typo.

**`terraform validate`** catches those mistakes locally in under a second. It checks whether your configuration is **syntactically valid** and **internally consistent** against the downloaded provider schemas, without touching cloud APIs or remote state.

- **Prerequisite:** You must run `terraform init` (or `terraform init -backend=false` in CI) first so Terraform has the provider schemas on disk.
- **What `validate` catches:** Missing quotes or braces, misspelled resource/data types, missing required arguments, wrong value types, unknown references, and circular dependencies (`depends_on` cycles).
- **What `validate` CANNOT catch:** Whether an AWS AMI ID actually exists, whether your IAM user has permission to create it, or whether someone else in the world already owns the S3 bucket name you picked. Those only show up when Terraform talks to the cloud during `plan` or `apply`.
- **Machine-readable output:** Pass `-json` for editor or CI tools. It outputs `valid`, `error_count`, `warning_count`, and `diagnostics`. A config can report `"valid": true` even when `warning_count > 0` (for example, when using a deprecated argument).

### 3c.2: Required Comparison: `terraform init` vs. `terraform validate`

| Dimension | `terraform init` | `terraform validate` |
|---|---|---|
| Main job | Sets up the working directory (backend, providers, modules, lock file) | Checks HCL syntax, schemas, types, and internal consistency |
| Calls remote services? | Yes (downloads plugins/modules; connects to backend unless `-backend=false`) | Never (100% local; ignores remote state and cloud APIs) |
| Prerequisite | `.tf` files in directory | Directory already initialized (`terraform init`) |
| Typical CI order | Step 2 (after `fmt -check`) | Step 3 (immediately after `init -backend=false`) |

### 3c.3: Mini-Quiz: `terraform validate`

*Original certification-style practice questions.*

**O3-MQ07** `[true-false]`
`terraform validate` calls cloud provider APIs to confirm that an AMI ID exists and your IAM permissions are sufficient.
- A. True
- B. False

**O3-MQ08** `[single]`
What prerequisite is required before running `terraform validate`?
- A. A saved plan file created with `-out`.
- B. An initialized working directory with providers and modules installed.
- C. An active remote backend with at least one applied resource.

**O3-MQ09** `[multi(2)]`
Which two issues can `terraform validate` catch? (**Select TWO**)
- A. HCL syntax errors (such as missing closing quotes or braces).
- B. Missing required arguments on a resource block.
- C. Insufficient AWS IAM permissions at runtime.
- D. Whether an S3 bucket name is already taken by another AWS account.

<details>
<summary>Show answers</summary>

- **O3-MQ07: B (False)**
  - **Why it's correct:** `validate` checks syntax and schemas locally without calling remote provider APIs or inspecting remote state.
  - **Why A is wrong:** Cloud API checks happen during `plan` and `apply`.
- **O3-MQ08: B**
  - **Why it's correct:** `validate` needs provider schemas and module definitions downloaded by `terraform init`.
  - **Why the others are wrong:** **A & C.** Neither a plan file nor existing state is required.
- **O3-MQ09: A, B**
  - **Why it's correct:** Syntax errors (A) and missing required schema arguments (B) are checked locally.
  - **Why the others are wrong:** **C & D.** Both require live AWS API calls during `plan`/`apply`.

</details>

---

## Objective 3d: Generate and review an execution plan (`terraform plan`)

*Sources: [Command: plan (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/plan), [Command: show (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/show), [Resource Graph (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/graph)*

### 3d.1: What `terraform plan` Actually Does Behind the Scenes

When you run `terraform plan`, Terraform walks through four steps:

1. Reads your `.tf` files and your current state.
2. **Refreshes** state (by default) by acquiring a state lock and asking each provider API what currently exists in the real world.
3. Compares what you asked for against what actually exists.
4. Prints the execution plan diff without changing a single real resource.

Here are the planning modes and options you will meet both on the job and on the exam:

| Flag | Real-World Scenario |
|---|---|
| `-out=tfplan` | **Saved plan:** You run `plan` at 11:45 AM, get your tech lead's approval, go to lunch, and apply at 1:00 PM. Passing `tfplan` to `apply` guarantees Terraform runs *that exact approved plan* and nothing that changed while you were eating. |
| `-refresh-only` | **Safe drift inspection:** A teammate changed a resource tag manually in the console. `terraform plan -refresh-only` previews updating **state only** to match reality, without changing any cloud resource. *(Remember: `plan -refresh-only` only previews; `apply -refresh-only` writes the state update.)* |
| `-destroy` | Previews tearing down every resource managed by the workspace before actually running `terraform destroy`. |
| `-replace=ADDRESS` | **Force rebuild:** A web server (`aws_instance.web`) has a corrupted OS, even though your `.tf` file has not changed. `-replace=aws_instance.web` forces Terraform to destroy and recreate that specific instance on the next apply. |
| `-refresh=false` | Skips querying live provider APIs and plans purely from cached state. Faster on huge estates, but blind to external drift. |
| `-target=ADDRESS` | Restricts planning to one resource and its dependencies. Reserve this for emergency recovery; routine use leaves the rest of your workspace out of sync. |
| `-detailed-exitcode` | For CI scripts: exits `0` (no changes), `1` (error), or `2` (succeeded with changes present). |
| `-var 'K=V'` / `-var-file=FILE` | Passes input variable values directly on the CLI. |

> **Deprecated commands (recognise and avoid):** `terraform refresh` overwrote your state file immediately without showing you a plan first; use `terraform plan -refresh-only` + `terraform apply -refresh-only` instead. `terraform taint` marked resources in state directly; use `-replace=ADDRESS` instead.

### 3d.2: Reading Plan Output Symbols

Always read the symbol next to every resource before typing `yes`:

| Symbol | Meaning |
|---|---|
| `+` | Create a brand-new resource |
| `-` | Destroy an existing resource (read this twice!) |
| `~` | Update an existing resource in place |
| `-/+` | Replace (destroy old resource first, then create the new one) |
| `+/-` | Replace with `create_before_destroy = true` (create new resource first to reduce downtime, then destroy the old one) |
| `<=` | Read a data source (deferred to apply because an input value is not known until apply time) |

### 3d.3: Saved Plans, `terraform show`, and Safe CI Scripting

In CI/CD pipelines, saving a plan lets automated security/policy tools inspect the exact change before anyone approves the apply:

```bash
# 1. Initialize PLAN_EXIT first so exit code 0 never leaves it unset!
PLAN_EXIT=0
terraform plan -detailed-exitcode -out=tfplan || PLAN_EXIT=$?
# 0 = no changes, 1 = error, 2 = changes detected

# 2. Inspect the saved plan in human-readable text or JSON
terraform show tfplan
terraform show -json tfplan | jq .

# 3. Apply the exact saved plan (no interactive prompt)
if [ "$PLAN_EXIT" -eq 2 ]; then
  terraform apply tfplan
fi
```

> **Security warning:** Saved plan files (`tfplan`) are **not encrypted**. They contain your configuration, state snapshot, and every variable value (including `sensitive = true` values) in plaintext. Never commit `tfplan` to Git or publish it in open CI logs.

### 3d.4: Four Handy Companion Commands (`output`, `console`, `providers`, `graph`)

Beyond `init`, `plan`, and `apply`, four everyday commands save you hours of guesswork:

- **`terraform show [file]`:** Prints your full current state in readable form (or `-json`), or prints the contents of a saved plan file if you pass its path (`terraform show tfplan`).
- **`terraform output [NAME]`:** Prints root module outputs from state (add `-raw` or `-json` when piping values into shell scripts).
- **`terraform console`:** Opens an interactive scratchpad connected to your current state so you can test expressions like `upper("hello")` or `cidrsubnet("10.0.0.0/16", 8, 2)` safely without running a plan.
- **`terraform providers`:** Prints a tree of every provider required by your root module and all child modules (great for hunting down version conflicts).
- **`terraform graph`:** Outputs Terraform's dependency graph in Graphviz DOT format so you can turn it into a diagram (`terraform graph | dot -Tsvg > graph.svg`).

### 3d.5: Hands-On Lab: Saved Plans, `show`, `-refresh-only`, and Companion Tools

Use [examples/03-core-workflow/](./examples/03-core-workflow/main.tf) (`✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`):

```bash
cd examples/03-core-workflow
terraform init
terraform plan -out=tfplan
terraform show tfplan
terraform apply tfplan
terraform output
terraform providers
terraform graph | head -n 10
```

Now simulate external drift: delete `workflow_notes.txt` by hand, then run `terraform plan -refresh-only` to preview updating state without recreating the file, followed by `terraform apply -refresh-only` to accept that state update. Clean up with `terraform destroy` and delete `tfplan`.

### 3d.6: Mini-Quiz: `terraform plan`

*Original certification-style practice questions.*

**O3-MQ10** `[true-false]`
Running `terraform plan -refresh-only` immediately writes the refreshed resource state back to `terraform.tfstate`.
- A. True
- B. False

**O3-MQ11** `[single | command]`
What does `terraform plan -out=tfplan` do?
- A. Saves the exact execution plan to `tfplan` so you can inspect or apply it later.
- B. Exports `terraform.tfstate` as encrypted JSON.
- C. Automatically runs `terraform apply` immediately after planning.

**O3-MQ12** `[multi(2)]`
Which two symbols can appear in `terraform plan` output? (**Select TWO**)
- A. `+` (create)
- B. `~` (update in place)
- C. `!` (force-push state)
- D. `?` (skip provider check)

<details>
<summary>Show answers</summary>

- **O3-MQ10: B (False)**
  - **Why it's correct:** `terraform plan -refresh-only` only creates a preview of state changes; it does not write to state. You must run `terraform apply -refresh-only` to save the updated state.
  - **Why A is wrong:** Confuses `plan -refresh-only` with the deprecated `terraform refresh` command (which did overwrite state immediately).
- **O3-MQ11: A**
  - **Why it's correct:** `-out=tfplan` writes the exact binary plan to disk for later review (`terraform show tfplan`) and execution (`terraform apply tfplan`).
  - **Why the others are wrong:** **B.** Plan files are not encrypted and are distinct from `terraform show -json`. **C.** `plan` never applies changes.
- **O3-MQ12: A, B**
  - **Why it's correct:** `+` marks creation and `~` marks in-place updates.
  - **Why the others are wrong:** **C & D.** Neither `!` nor `?` is a Terraform plan symbol.

</details>

---

## Objective 3e: Apply changes to infrastructure (`terraform apply`)

*Sources: [Command: apply (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/apply), [Apply Terraform Configuration](https://developer.hashicorp.com/terraform/tutorials/cli/apply)*

### 3e.1: Two Ways to Run `terraform apply`

1. **Automatic plan mode (`terraform apply`):** Builds a fresh plan, prints it, and waits for you to type `yes` (unless you pass `-auto-approve`). You can pass planning flags like `-var`, `-replace`, or `-refresh-only`.
2. **Saved plan mode (`terraform apply tfplan`):** Applies the exact actions saved inside `tfplan` with **no confirmation prompt** (saving the plan counts as approval) and **no planning flags allowed** (you cannot sneak in `-var` overrides at apply time).

**Handy `apply` flags:**

- `-auto-approve`: Skips typing `yes` (for automated pipelines after plan review).
- `-parallelism=n`: Controls how many resources Terraform touches simultaneously (default: **10**).
- `-lock-timeout=30s`: Waits and retries for 30 seconds if a teammate currently holds the state lock, instead of failing instantly.
- `-lock=false`: Disables locking (avoid in shared environments).
- `-compact-warnings` / `-json`: Shortens warnings or emits structured JSON logs.

### 3e.2: Required Comparison: `terraform plan` vs. `terraform apply`

| Dimension | `terraform plan` | `terraform apply` |
|---|---|---|
| Modifies real infrastructure? | Never | Yes (except with `-refresh-only`) |
| Writes to state file? | Never | Yes (saves every completed resource change) |
| Acquires state lock? | Yes by default (during refresh, unless `-lock=false`) | Yes by default (unless `-lock=false`) |
| Prompts for `yes`? | No | Yes (unless `-auto-approve` or a saved plan file is given) |
| Accepts `-out=FILE` / `-detailed-exitcode`? | Yes | No |

### 3e.3: What Happens When `apply` Fails Halfway?

**Scenario:** Your configuration defines a network, a security group, and a database. You run `terraform apply`. Terraform creates the network and security group, then crashes on the database because your AWS account hit a database quota limit.

Beginners often assume Terraform has a magic "Undo" button that rolls everything back like a bank transfer. **Terraform never rolls back automatically.** Instead:

1. Terraform stops execution and prints the error.
2. It **saves the network and security group into state** so it does not forget what it just built.
3. It releases the state lock and exits with a non-zero error code.
4. **How you recover:** Fix the quota limit (or the bad path/permission) and run `terraform apply` again. Because the first two resources are already in state, Terraform picks up cleanly and creates only the missing database.

### 3e.4: Mini-Quiz: `terraform apply`

*Original certification-style practice questions.*

**O3-MQ13** `[true-false]`
When you run `terraform apply tfplan` using a saved plan file, Terraform prompts you to type `yes` before executing.
- A. True
- B. False

**O3-MQ14** `[single]`
What is Terraform's default maximum parallelism (`-parallelism`) for concurrent resource operations during `apply`?
- A. 1
- B. 5
- C. 10

**O3-MQ15** `[multi(2)]`
What happens when `terraform apply` fails halfway through creating several resources? (**Select TWO**)
- A. Infrastructure may remain partially applied.
- B. Terraform automatically rolls back and destroys every resource created earlier in that run.
- C. Terraform updates the state file to record the resources that succeeded.
- D. Terraform deletes `terraform.tfstate`.

<details>
<summary>Show answers</summary>

- **O3-MQ13: B (False)**
  - **Why it's correct:** Applying a saved plan file executes immediately with no confirmation prompt because saving the plan is treated as approval.
  - **Why A is wrong:** Interactive approval only happens in automatic plan mode without `-auto-approve`.
- **O3-MQ14: C**
  - **Why it's correct:** Default `-parallelism` is `10`.
  - **Why the others are wrong:** **A & B.** Both are smaller than Terraform's default of `10`.
- **O3-MQ15: A, C**
  - **Why it's correct:** Terraform leaves completed resources intact (A) and records them in state (C) so a subsequent apply can finish cleanly.
  - **Why the others are wrong:** **B.** Terraform has no automatic rollback. **D.** State is preserved so Terraform does not lose track of created resources.

</details>

---

## Objective 3f: Destroy Terraform-managed infrastructure (`terraform destroy`)

*Sources: [Command: destroy (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/destroy)*

### 3f.1: Cleaning Up Without Leaving Weekend Cloud Bills

**Scenario:** Your Friday lab session is over. You spun up a test network, two servers, and a database. Leaving them running over the weekend costs money, and deleting them in the wrong order by hand fails because AWS refuses to delete a network while servers still sit inside it.

**`terraform destroy`** is a convenience alias for:

```bash
terraform apply -destroy
```

It builds a destroy plan (you can preview it first with `terraform plan -destroy`), asks you to confirm (`yes`), and tears everything down in **reverse dependency order** (servers first, then security groups, then the network). Afterward, your `terraform.tfstate` file is still on disk, now cleanly tracking zero resources.

> Avoid using `-target=ADDRESS` during routine destroys; pulling one piece out of a dependency web can leave neighbouring resources broken.

### 3f.2: Mini-Quiz: `terraform destroy`

*Original certification-style practice questions.*

**O3-MQ16** `[true-false]`
`terraform destroy` is a convenience alias for `terraform apply -destroy`.
- A. True
- B. False

**O3-MQ17** `[single]`
In what order does Terraform destroy resources?
- A. Random order.
- B. Reverse dependency order.
- C. Alphabetical order by resource type.

**O3-MQ18** `[multi(2)]`
Which two statements about `-target` during `terraform destroy` are accurate? (**Select TWO**)
- A. It should be used cautiously for exceptional cases because routine use risks drift or broken dependencies.
- B. It is HashiCorp's recommended flag for everyday destroy workflows.
- C. It restricts destruction to the specified resource and any resources that depend on it.
- D. It always destroys every resource in the entire workspace regardless of the target address.

<details>
<summary>Show answers</summary>

- **O3-MQ16: A (True)**
  - **Why it's correct:** `terraform destroy` runs the same destroy mode as `terraform apply -destroy`.
  - **Why B is wrong:** Both commands execute the exact same workflow.
- **O3-MQ17: B**
  - **Why it's correct:** Terraform walks the dependency graph in reverse so dependent objects are removed before the objects they rely on.
  - **Why the others are wrong:** **A & C.** Random or alphabetical deletion causes provider dependency errors.
- **O3-MQ18: A, C**
  - **Why it's correct:** `-target` narrows scope to the target and its dependents (C) and is intended for exceptional situations only (A).
  - **Why the others are wrong:** **B.** HashiCorp warns against routine `-target` use. **D.** Targeting specifically limits scope rather than destroying everything.

</details>

---

## Objective 3g: Apply formatting and style adjustments (`terraform fmt`)

*Sources: [Command: fmt (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/fmt), [Format Configuration](https://developer.hashicorp.com/terraform/tutorials/configuration-language/troubleshooting-workflow#format-the-configuration)*

### 3g.1: Ending the Spacing Debate Permanently

Nothing triggers a 40-comment pull request argument faster than two spaces versus four spaces. **`terraform fmt`** settles that debate once and for all by giving you zero configuration options to argue about. There is no `.terraform-fmt.conf` file; every Terraform codebase in the world uses the exact same canonical style (two-space indentation, aligned `=` signs on consecutive single-line arguments, tidy whitespace).

Two facts that surprise people:

- `terraform fmt` does **not** reorder arguments or blocks, and it does **not** require `terraform init` (it only reads `.tf` and `.tfvars` text).
- **`terraform fmt -diff` still edits your files on disk** unless you also add `-write=false` or `-check`!

| Flag | What It Actually Does |
|---|---|
| `-recursive` | Formats files in all subdirectories as well as the current folder. |
| `-check` | Checks formatting **without changing any files**; exits `0` if clean, non-zero if any file needs formatting. Perfect for CI gates. |
| `-diff` | Prints formatting diffs. **Still rewrites files unless paired with `-write=false` or `-check`.** |
| `-write=false` | Prevents overwriting files on disk (pair with `-diff` for a dry-run diff preview). |
| `-list=false` | Hides the list of filenames that were formatted. |

### 3g.2: Hands-On Lab: Validation and Formatting

- **Directory:** [examples/03-validate-fmt/](./examples/03-validate-fmt/main.tf)
- **Validation status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`

```hcl
terraform {
  required_version = ">= 1.12.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "formatted" {
  content  = "Clean formatting and valid syntax."
  filename = "${path.module}/formatted.txt"
}
```

**Try it yourself:**

1. Run `cd examples/03-validate-fmt && terraform init && terraform validate && terraform fmt -check` (both succeed cleanly).
2. Mess up the indentation or add random spaces around `=` in `main.tf`, then run `terraform fmt -check -diff` (shows the diff and exits non-zero without editing the file).
3. Run `terraform fmt` to tidy it automatically, then verify `terraform fmt -check` exits `0`.
4. Introduce a typo like `local_fil` or delete `filename`, and run `terraform validate` to watch it catch the schema bug immediately. Restore `main.tf` when done.

### 3g.3: Mini-Quiz: `terraform fmt`

*Original certification-style practice questions.*

**O3-MQ19** `[true-false]`
`terraform fmt` rewrites `.tf` and `.tfvars` files into Terraform's canonical formatting style.
- A. True
- B. False

**O3-MQ20** `[single | command]`
Which command checks whether `.tf` files follow canonical formatting **without modifying any files** and returns a non-zero exit code if changes are needed?
- A. `terraform fmt -diff`
- B. `terraform fmt -check`
- C. `terraform fmt -recursive`

**O3-MQ21** `[multi(2)]`
Which two statements accurately describe `terraform fmt`? (**Select TWO**)
- A. `-recursive` formats files inside subdirectories too.
- B. `-check` returns a non-zero exit code when any file needs reformatting.
- C. Style rules can be customized through a `.terraform-fmt.conf` file.
- D. It requires a saved `tfplan` file before it can run.

<details>
<summary>Show answers</summary>

- **O3-MQ19: A (True)**
  - **Why it's correct:** `terraform fmt` formats `.tf` and `.tfvars` files into canonical HCL style.
  - **Why B is wrong:** Formatting is the command's exact purpose.
- **O3-MQ20: B**
  - **Why it's correct:** `-check` disables writing and returns a non-zero exit code if any file is unformatted.
  - **Why the others are wrong:** **A.** `-diff` alone still writes changes to disk unless combined with `-write=false` or `-check`. **C.** `-recursive` modifies files in subdirectories.
- **O3-MQ21: A, B**
  - **Why it's correct:** `-recursive` walks subdirectories (A) and `-check` fails CI when formatting is needed (B).
  - **Why the others are wrong:** **C.** `terraform fmt` has no configuration file. **D.** `fmt` does not even need `init`, let alone a plan file.

</details>

---

## How HashiCorp Can Test This

1. **Look-alike command traps:**
   - `fmt` = formatting only (no `init` needed).
   - `validate` = offline syntax & schema check (`init` required, never calls cloud APIs).
   - `plan` = checks real infrastructure & state (calls provider APIs unless `-refresh=false`).
2. **`plan -refresh-only` vs. `apply -refresh-only` vs. `terraform refresh`:**
   - `plan -refresh-only` previews state updates only (writes nothing).
   - `apply -refresh-only` writes **state only** (never modifies cloud resources).
   - `terraform refresh` is **deprecated** because it skips review.
3. **The `fmt -diff` gotcha:** `-diff` prints diffs **and still edits files** unless you add `-write=false` or `-check`.
4. **`-replace` vs. `taint`:** `terraform apply -replace=ADDRESS` is the modern flag; `terraform taint` is deprecated.
5. **Saved plans (`-out=tfplan`):** `terraform apply tfplan` runs without prompting, rejects extra `-var` flags, and `tfplan` files store secrets in plaintext.
6. **`-detailed-exitcode` numbers:** `0` = no changes, `1` = error, `2` = changes detected.

---

## Objective 3 Quiz

*These are original certification-style practice questions aligned to Terraform 1.12. Note your answers before opening **Show answers**.*

**O3-Q01** `[true-false]`
Running `terraform plan` automatically runs `terraform init` if the working directory has not yet been initialized.
- A. True
- B. False

*Source: [Command: init (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/init)*

**O3-Q02** `[true-false]`
When run without a saved plan file or `-auto-approve`, `terraform apply` immediately applies changes without asking for user confirmation.
- A. True
- B. False

*Source: [Command: apply (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/apply)*

**O3-Q03** `[single | command]`
Which command verifies that `.tf` files follow canonical Terraform formatting without rewriting them?
- A. `terraform fmt`
- B. `terraform fmt -check`
- C. `terraform validate -style`
- D. `terraform plan -style-check`

*Source: [Command: fmt (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/fmt)*

**O3-Q04** `[single | command]`
You generated a saved execution plan with `terraform plan -out=tfplan`. Which command applies that exact saved plan?
- A. `terraform apply tfplan`
- B. `terraform apply -plan=tfplan`
- C. `terraform plan -apply=tfplan`
- D. `terraform init -from-plan=tfplan`

*Source: [Command: apply (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/apply)*

**O3-Q05** `[multi(3) | command]`
Which three actions does `terraform init` perform? (**Select THREE**)
- A. Downloads and installs required provider plugins.
- B. Generates an execution plan comparing state to real resources.
- C. Initializes the configured state backend.
- D. Validates every expression against live cloud APIs.
- E. Downloads remote child modules referenced in `module` blocks.
- F. Provisions managed infrastructure resources.

*Source: [Command: init (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/init)*

**O3-Q06** `[true-false]`
You can reference input variables (`var.*`) inside a `backend` block to build dynamic state file paths.
- A. True
- B. False

*Source: [Backend Configuration (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend)*

**O3-Q07** `[single | scenario]`
`terraform apply` successfully creates two of three resources, then hits a provider API error on the third resource. What does Terraform do?
- A. Automatically rolls back and destroys the two created resources before exiting.
- B. Stops execution, saves the two created resources in state, releases the lock, and exits with an error.
- C. Retries creating the third resource indefinitely until it succeeds.
- D. Deletes the state file so you can start over cleanly.

*Source: [Command: apply (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/apply)*

**O3-Q08** `[single | command]`
Someone modified a managed cloud resource manually outside Terraform. What is the recommended command sequence to inspect and accept the real-world state into `terraform.tfstate` without changing infrastructure?
- A. `terraform refresh`
- B. `terraform plan -refresh-only` followed by `terraform apply -refresh-only`
- C. `terraform state pull`, hand-edit JSON, and `terraform state push`
- D. `terraform apply -target=all`

*Source: [Command: plan (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/plan#planning-modes)*

**O3-Q09** `[true-false]`
`terraform validate` requires an initialized working directory with provider plugins and modules installed.
- A. True
- B. False

*Source: [Command: validate (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/validate)*

**O3-Q10** `[single | scenario]`
In an HCP Terraform VCS-driven workflow, what is the purpose of a speculative plan on a pull request?
- A. Automatically applying pull request changes straight to production.
- B. Previewing the planned infrastructure diff of a pull request before merging, without locking or applying.
- C. Deleting stale branches from Git.
- D. Encrypting `.tf` files inside the repository.

*Source: [Remote Operations](https://developer.hashicorp.com/terraform/cloud-docs/run/remote-operations)*

**O3-Q11** `[multi(3) | command]`
Which three are valid flags for `terraform plan`? (**Select THREE**)
- A. `-destroy`
- B. `-refresh-only`
- C. `-auto-approve`
- D. `-out=FILENAME`
- E. `-upgrade`

*Source: [Command: plan (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/plan)*

**O3-Q12** `[true-false]`
A saved plan file created with `terraform plan -out=tfplan` is automatically encrypted so sensitive variable values cannot be read from it.
- A. True
- B. False

*Source: [Command: plan (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/plan#out-filename)*

**O3-Q13** `[single | command]`
What does `terraform fmt -recursive` do?
- A. Formats `.tf` files in the current directory only.
- B. Formats `.tf` and `.tfvars` files in the current directory and all subdirectories.
- C. Formats files and runs `terraform validate` automatically.
- D. Formats files and commits them to Git.

*Source: [Command: fmt (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/fmt)*

**O3-Q14** `[multi(2) | command]`
Which two statements accurately describe `terraform destroy`? (**Select TWO**)
- A. It is a convenience alias for `terraform apply -destroy`.
- B. It requires a saved plan file before it can run.
- C. It prompts for interactive confirmation before deleting resources (unless `-auto-approve` is passed).
- D. It deletes only resources that are commented out in `.tf` files.
- E. It permanently deletes `terraform.tfstate` from disk.

*Source: [Command: destroy (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/destroy)*

**O3-Q15** `[single]`
What is the default maximum number of concurrent resource operations during `terraform apply`?
- A. 1
- B. 5
- C. 10
- D. 20

*Source: [Command: apply (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/apply)*

**O3-Q16** `[true-false]`
`terraform validate` detects circular dependencies (such as a `depends_on` cycle) and reports an error.
- A. True
- B. False

*Source: [Command: validate (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/validate)*

**O3-Q17** `[single | command]`
An AWS EC2 instance (`aws_instance.web`) is in a degraded state, and you need Terraform to destroy and recreate it on the next apply even though its configuration has not changed. Which command is recommended in Terraform 1.12?
- A. `terraform apply -replace=aws_instance.web`
- B. `terraform plan -destroy-target=aws_instance.web`
- C. `terraform taint aws_instance.web`
- D. `terraform apply -target=aws_instance.web`

*Source: [Command: plan (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/plan#replace-address)*

**O3-Q18** `[multi(2) | command]`
Which two statements about the `-target` option are true? (**Select TWO**)
- A. It is recommended for everyday runs to make normal applies faster.
- B. It scopes planning/applying to the specified resource address and its dependencies.
- C. Routine use can cause configuration drift across unmanaged parts of the workspace.
- D. It works with `plan` and `apply`, but cannot be used with `destroy`.

*Source: [Command: plan (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/plan#target-address)*

**O3-Q19** `[single | command]`
Your CI pipeline saved a binary plan file named `tfplan` using `terraform plan -out=tfplan`. Which command converts that saved plan into machine-readable JSON for an automated policy check?
- A. `terraform plan -json tfplan`
- B. `terraform show -json tfplan`
- C. `terraform state pull tfplan`
- D. `terraform output -json tfplan`

*Source: [Command: show (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/show)*

**O3-Q20** `[true-false]`
You can customize `terraform fmt` indentation width (for example from 2 spaces to 4 spaces) by placing a `.terraform-fmt.conf` file in your project root.
- A. True
- B. False

*Source: [Command: fmt (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/fmt)*

**O3-Q21** `[single | command]`
What exit code does `terraform plan -detailed-exitcode` return when the plan succeeds with **no changes** needed?
- A. `0`
- B. `1`
- C. `2`
- D. `3`

*Source: [Command: plan (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/plan#detailed-exitcode)*

**O3-Q22** `[multi(3)]`
Which three files or directories should **NOT** be committed to version control? (**Select THREE**)
- A. `.terraform/`
- B. `terraform.tfstate`
- C. `.terraform.lock.hcl`
- D. `secrets.auto.tfvars` (containing plaintext API keys)
- E. `main.tf`

*Source: [Dependency Lock File (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/files/dependency-lock)*

**O3-Q23** `[true-false]`
Running `terraform plan -refresh-only` modifies your real cloud infrastructure to revert external drift.
- A. True
- B. False

*Source: [Command: plan (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/plan#planning-modes)*

**O3-Q24** `[single | command]`
You want to interactively test how `cidrsubnet("10.0.0.0/16", 8, 2)` and other HCL expressions evaluate against your current state without creating a plan or modifying infrastructure. Which command should you use?
- A. `terraform output`
- B. `terraform console`
- C. `terraform providers`
- D. `terraform graph`

*Source: [Command: console (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/console)*

**O3-Q25** `[single | command]`
An engineer runs `terraform fmt -diff` (with no other flags) on an unformatted `main.tf`. What happens?
- A. Terraform prints the diff and leaves `main.tf` untouched on disk.
- B. Terraform prints the diff AND rewrites `main.tf` on disk.
- C. Terraform fails with an error because `-diff` requires `-init`.
- D. Terraform formats only `.tfvars` files and skips `.tf` files.

*Source: [Command: fmt (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/fmt)*

<details>
<summary>Show answers</summary>

### Objective 3 Answer Key

**O3-Q01: B (False)**
- **Why it's correct:** `terraform plan` never runs `terraform init` for you. If the folder has not been initialized yet, Terraform stops and asks you to run `terraform init` first so the providers and backend are ready.
- **Why A is wrong:** Downloading plugins and connecting to the backend are strictly `terraform init`'s job.

**O3-Q02: B (False)**
- **Why it's correct:** By default, `terraform apply` shows you the plan and pauses for you to type `yes` before touching real infrastructure. You only skip that prompt if you pass `-auto-approve` or apply a saved `tfplan` file.
- **Why A is wrong:** Applying changes without confirmation by default would make accidental outages far too easy.

**O3-Q03: B**
- **Why it's correct:** `terraform fmt -check` scans your `.tf` files and returns a non-zero exit code if any file needs formatting, without editing a single character on disk. That is why CI pipelines use it.
- **Why the others are wrong:**
  - **A.** Plain `terraform fmt` automatically rewrites your files.
  - **C & D.** Neither `-style` nor `-style-check` is a valid Terraform flag.

**O3-Q04: A**
- **Why it's correct:** Simply pass the saved plan filename straight to `terraform apply` (`terraform apply tfplan`). Terraform executes that exact saved plan with no confirmation prompt.
- **Why the others are wrong:**
  - **B, C, D.** None of `-plan=`, `plan -apply=`, or `init -from-plan=` exists in Terraform.

**O3-Q05: A, C, E**
- **Why it's correct:** `terraform init` sets up your folder by installing provider plugins (A), configuring the state backend (C), and downloading remote child modules (E).
- **Why the others are wrong:**
  - **B.** Creating an execution plan is `terraform plan`.
  - **D.** `validate` runs offline; live API checks happen during `plan` and `apply`.
  - **F.** Provisioning real resources happens during `terraform apply`.

**O3-Q06: B (False)**
- **Why it's correct:** Terraform has to set up the backend at the very start of `terraform init`, before it reads any input variables or locals. To pass dynamic bucket names or keys, use `-backend-config` partial configuration instead.
- **Why A is wrong:** Putting `var.*` inside a `backend` block causes an error during `terraform init`.

**O3-Q07: B**
- **Why it's correct:** Terraform does not have an automatic rollback button. When resource #3 fails, Terraform stops, saves resources #1 and #2 in state so they are not forgotten, releases the lock, and exits with an error so you can fix the bug and run `apply` again.
- **Why the others are wrong:**
  - **A.** Terraform never rolls back already-created resources automatically.
  - **C.** It exits immediately after reporting the error instead of looping forever.
  - **D.** Deleting state would make Terraform forget the two resources it just created.

**O3-Q08: B**
- **Why it's correct:** Running `terraform plan -refresh-only` lets you safely preview how state will be updated to match the manual cloud edit, and `terraform apply -refresh-only` saves that state update without changing the real resource.
- **Why the others are wrong:**
  - **A.** `terraform refresh` is deprecated because it overwrites your state file immediately with no preview.
  - **C.** Never edit state JSON by hand.
  - **D.** Standard `apply` reverts your real resource, and `all` is not a valid resource address.

**O3-Q09: A (True)**
- **Why it's correct:** `terraform validate` checks your `.tf` files against the provider schemas and module code downloaded by `terraform init`. Without `init`, Terraform does not know what arguments each resource supports.
- **Why B is wrong:** Running `validate` in an uninitialized folder fails with missing provider/module errors.

**O3-Q10: B**
- **Why it's correct:** A speculative plan runs automatically on a pull request so reviewers can see the exact infrastructure diff before clicking "Merge", without locking the workspace or applying any change.
- **Why the others are wrong:**
  - **A.** Speculative plans are preview-only and can never be applied.
  - **C & D.** They neither delete Git branches nor encrypt `.tf` files.

**O3-Q11: A, B, D**
- **Why it's correct:** `terraform plan` supports `-destroy` (preview teardown, A), `-refresh-only` (preview state-only sync, B), and `-out=FILENAME` (save the plan to a file, D).
- **Why the others are wrong:**
  - **C.** `-auto-approve` belongs to `apply` and `destroy`, since `plan` never prompts for approval.
  - **E.** `-upgrade` belongs to `terraform init`.

**O3-Q12: B (False)**
- **Why it's correct:** Local `.tfplan` files are **not encrypted**. They store your configuration, state snapshot, and every input variable value (including `sensitive = true` values) in readable form, so protect them like secrets.
- **Why A is wrong:** Assuming plan files are encrypted is a common security mistake.

**O3-Q13: B**
- **Why it's correct:** Adding `-recursive` tells `terraform fmt` to format `.tf` and `.tfvars` files in the current folder AND every nested subfolder (like `modules/`).
- **Why the others are wrong:**
  - **A.** Formatting only the current folder is what `terraform fmt` does *without* `-recursive`.
  - **C & D.** `fmt` only formats code; it never runs `validate` or Git commits.

**O3-Q14: A, C**
- **Why it's correct:** `terraform destroy` is shorthand for `terraform apply -destroy` (A), and it pauses to ask for `yes` before deleting anything unless you pass `-auto-approve` (C).
- **Why the others are wrong:**
  - **B.** You do not need a saved plan file to run `terraform destroy`.
  - **D.** It destroys *all* resources tracked in the workspace, not only commented-out blocks.
  - **E.** The state file stays on disk, now recording zero resources.

**O3-Q15: C**
- **Why it's correct:** By default, Terraform walks the dependency graph with up to **10** concurrent operations (`-parallelism=10`).
- **Why the others are wrong:**
  - **A, B, D.** `1`, `5`, and `20` are valid values you can pass manually, but Terraform's built-in default is `10`.

**O3-Q16: A (True)**
- **Why it's correct:** Because `terraform validate` checks internal consistency, it catches dependency cycles (like Resource A depending on Resource B while Resource B depends on Resource A) locally before you run `plan`.
- **Why B is wrong:** You do not need to wait until `apply` to discover circular dependencies.

**O3-Q17: A**
- **Why it's correct:** `terraform apply -replace=aws_instance.web` tells Terraform to plan and execute a clean destroy-and-recreate of that exact server without needing to edit your `.tf` files.
- **Why the others are wrong:**
  - **B.** `-destroy-target` is not a real flag.
  - **C.** `terraform taint` is deprecated because it mutates state directly without showing a plan first.
  - **D.** `-target` only narrows which resource Terraform checks; if nothing changed in code, it will not rebuild the server.

**O3-Q18: B, C**
- **Why it's correct:** `-target` focuses Terraform on one resource and its dependencies (B), and using it as a daily habit leaves other resources un-checked and causes drift over time (C).
- **Why the others are wrong:**
  - **A.** HashiCorp explicitly advises using `-target` only for exceptional recovery, never for routine runs.
  - **D.** `-target` works on `plan`, `apply`, and `destroy`.

**O3-Q19: B**
- **Why it's correct:** `terraform show -json tfplan` reads the saved binary `tfplan` file and prints a clean, documented JSON report that CI policy tools or `jq` can inspect.
- **Why the others are wrong:**
  - **A.** `terraform plan -json` runs a brand-new plan instead of reading your saved `tfplan`.
  - **C & D.** `state pull` downloads state, and `output` prints applied output values, not a saved plan.

**O3-Q20: B (False)**
- **Why it's correct:** `terraform fmt` intentionally has no configuration file so every Terraform repository follows the exact same formatting rules.
- **Why A is wrong:** There is no `.terraform-fmt.conf` file in Terraform.

**O3-Q21: A**
- **Why it's correct:** With `-detailed-exitcode`, `0` means the plan succeeded with **no changes** needed, `1` means an error happened, and `2` means changes were detected.
- **Why the others are wrong:**
  - **B.** `1` signals an error.
  - **C.** `2` signals that changes are waiting to be applied.
  - **D.** `3` is not used by `terraform plan -detailed-exitcode`.

**O3-Q22: A, B, D**
- **Why it's correct:** Keep `.terraform/` (large OS-specific plugin downloads, A), `terraform.tfstate` (contains plain-text secrets, B), and secret `.tfvars` files (D) out of Git.
- **Why the others are wrong:**
  - **C & E.** Both `.terraform.lock.hcl` (so teammates get identical plugins) and `main.tf` (your code!) **should** be committed to Git.

**O3-Q23: B (False)**
- **Why it's correct:** `terraform plan -refresh-only` is a read-only preview of state changes. It changes neither your cloud resources nor your state file. Even `terraform apply -refresh-only` only updates the state file and never touches real cloud infrastructure.
- **Why A is wrong:** Refresh-only mode never reverts or edits real cloud resources.

**O3-Q24: B**
- **Why it's correct:** `terraform console` opens an interactive prompt connected to your current state where you can test built-in functions (like `cidrsubnet()`) and expressions safely and see results right away.
- **Why the others are wrong:**
  - **A.** `terraform output` only prints `output` blocks already defined in your root module.
  - **C.** `terraform providers` lists which providers your configuration requires.
  - **D.** `terraform graph` outputs a Graphviz diagram of resource dependencies.

**O3-Q25: B**
- **Why it's correct:** By default, `terraform fmt` has `-write=true`. Adding `-diff` shows you what changed, **and still overwrites `main.tf` on disk**. To preview diffs without touching the file, add `-write=false` or `-check`.
- **Why the others are wrong:**
  - **A.** `-diff` alone does not stop Terraform from writing to disk.
  - **C.** `terraform fmt` does not require `init`.
  - **D.** `fmt` formats both `.tf` and `.tfvars` files.

</details>

---

## Quick Revision Summary

- **Core loop (3a):** `Write -> Plan -> Apply` (with `init` first and `destroy` for teardown).
- **`init` (3b):** Sets up backend, downloads providers & remote modules into `.terraform/`, writes `.terraform.lock.hcl`. Use `-upgrade`, `-migrate-state`, `-reconfigure`, `-backend-config`, `-backend=false`.
- **`validate` (3c):** Offline syntax & schema check; requires `init`; never calls cloud APIs.
- **`plan` (3d):** Refreshes state by default, previews diff (`+`, `-`, `~`, `-/+`, `+/-`), supports `-out=tfplan` (plaintext!), `-detailed-exitcode` (`0`/`1`/`2`), `-refresh-only` (preview only), `-replace=ADDR` (replaces deprecated `taint`), `-destroy`, `-refresh=false`.
- **Companion tools (3d):** `show` (state or saved `tfplan`), `output`, `console`, `providers`, `graph`.
- **`apply` (3e):** Executes automatic plan (prompts) or saved `tfplan` (no prompt, no planning flags); default `-parallelism=10`; no automatic rollback on partial failure.
- **`destroy` (3f):** Alias for `terraform apply -destroy`; destroys in reverse dependency order.
- **`fmt` (3g):** Opinionated formatter (no config file, no argument reordering); `-check` for CI; `-diff` still writes unless `-write=false` or `-check` is passed.

---

## Official References

- [Core Terraform Workflow (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x/core-workflow)
- [Command: init (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/init)
- [Command: validate (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/validate)
- [Command: plan (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/plan)
- [Command: apply (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/apply)
- [Command: destroy (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/destroy)
- [Command: fmt (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/fmt)
- [Command: show (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/show)
- [Command: console (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/console)
- [Resource Graph (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/graph)

---

> **Take a bow!** Seven sub-objectives, a whole toolkit of CLI commands, and a 25-question quiz later, you now know the daily rhythm of Terraform inside out. Better yet, `terraform fmt` has officially saved you from ever arguing about two spaces versus four spaces in a pull request again.
>
> **Quick score check:** This was the heaviest hands-on chapter so far, with lots of flags that look dangerously alike (`plan -refresh-only` vs. `apply -refresh-only`, `fmt -diff` vs. `fmt -check`). If you scored **less than 70%** on the quiz (fewer than 18 out of 25), take a proper break, come back with fresh eyes, and run through `examples/03-core-workflow/` and the comparison tables one more time. I mixed up these exact flags on my first run through the docs too. Once your fingers type `init`, `validate`, `plan`, and `apply` a few times, the whole workflow becomes second nature.

Next up: [Objective 4 (Part 1): Terraform configuration](./04-Terraform-configuration-part-1.md)
