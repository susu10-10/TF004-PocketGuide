[← README](./README.md) | [← Previous: Objective 5](./05-Terraform-modules.md) | [Next, Objective 7: Maintain Infrastructure with Terraform →](./07-Maintain-infrastructure-with-terraform.md)

# Objective 6: Terraform state management

Welcome to the operational heart of Terraform. Up to now, we focused on writing clean HCL. In Objective 6, we move into what actually keeps production infrastructure safe: **state**.

Terraform state is Terraform's memory. Lose it and Terraform does not forget HCL. It forgets what it owns. That is how a quiet Tuesday becomes an incident.

Before diving into backends, locks, and refactoring blocks, keep these three layers cleanly separated in your head:

1. **Configuration (`.tf` files):** What you *want* to exist (desired state).
2. **State (`terraform.tfstate`):** What Terraform *remembers* creating and mapping to real-world IDs.
3. **Real infrastructure:** What *actually* exists right now in AWS, Azure, GCP, or on your local disk.

Every time you run `terraform plan`, Terraform refreshes its memory (state) against reality, then compares that reality to your configuration. Notice that **real infrastructure is reality**; state is Terraform's recorded mapping and metadata cache of managed objects.

Here is our roadmap for Objective 6:

- [Objective 6a: Describe the local backend](#objective-6a-describe-the-local-backend)
- [Objective 6b: Describe state locking](#objective-6b-describe-state-locking)
- [Objective 6c: Configure remote state using the backend block](#objective-6c-configure-remote-state-using-the-backend-block)
- [Objective 6d: Manage resource drift and Terraform state](#objective-6d-manage-resource-drift-and-terraform-state)
- [How HashiCorp Can Test This](#how-hashicorp-can-test-this)
- [Objective 6 Quiz: Terraform State Management](#objective-6-quiz-terraform-state-management)
- [Quick Revision Summary](#quick-revision-summary)
- [Official References](#official-references)

---

## Objective 6a: Describe the local backend

*Primary sources: [Backend Type: local (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/local), [State Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state)*

### 6a.1: What Is a Backend?

A **backend** tells Terraform two things:
1. **Where** your state snapshots are stored (on your local disk vs in a shared remote store like S3, GCS, Azure Storage, or HCP Terraform).
2. **Where** Terraform operations run (locally on your machine, or remotely in HCP Terraform when using the `cloud` block).

Every Terraform working directory uses **exactly one** backend. If you do not write a `backend` (or `cloud`) block, Terraform defaults automatically to the **`local` backend**.

### 6a.2: How the Local Backend Works

The `local` backend stores state as a plain-text JSON file named `terraform.tfstate` right in your working directory. You rarely need to declare it explicitly, though it looks like this under the hood:

```hcl
terraform {
  backend "local" {
    path = "terraform.tfstate" # Optional; defaults to "terraform.tfstate"
  }
}
```

How local state files behave on disk:

- **`terraform.tfstate`:** Created on your first `terraform apply`. Contains every managed resource's real-world ID, attributes (including secrets in plaintext!), root outputs, `serial`, and `lineage`.
- **`terraform.tfstate.backup`:** Before overwriting an **existing** local state file on a subsequent write, Terraform copies the previous `terraform.tfstate` to `terraform.tfstate.backup`. (Notice: on the very first `apply` in a brand-new folder, there is no prior state yet, so `.backup` appears starting on the second state-modifying operation!)
- **Local state locking nuance (classic exam trap!):** The `local` backend **DOES** lock state on a single machine using **operating system file-locking APIs** (so two terminal windows on your own laptop do not corrupt the same file at once). What it **lacks** is **shared** locking across multiple engineers' laptops or CI runners.

### 6a.3: Local Backend vs Remote Backend

| Dimension | Local Backend (`backend "local"`) | Remote Backend (`s3`, `gcs`, `azurerm`, HCP Terraform) |
|---|---|---|
| **Where state lives** | `terraform.tfstate` on your local disk | Shared cloud object store or HCP Terraform |
| **State locking** | Single-machine OS system-API locking only (NOT shared across a team) | Shared distributed locking across all users and CI runners (opt-in on S3 via `use_lockfile = true`) |
| **Encryption at rest** | None (plaintext JSON on disk) | Supported via backend encryption (S3 SSE-KMS, GCS/Azure encryption, HCP Terraform default encryption) |
| **Backups & history** | Single local `terraform.tfstate.backup` file | Cloud bucket versioning or full state version history in HCP Terraform |
| **Team collaboration** | Unsafe (each laptop has its own copy, causing state divergence) | Built for teams and CI/CD pipelines |
| **Best use case** | Learning, local-only experiments, solo disposable projects | Any shared team, staging, or production environment |

### 6a.4: Anatomy of `terraform.tfstate`

Here is a trimmed snapshot of what sits inside a state file:

```json
{
  "version": 4,
  "terraform_version": "1.12.0",
  "serial": 3,
  "lineage": "a1b2c3d4-5678-90ab-cdef-1234567890ab",
  "outputs": {
    "instance_id": {
      "value": "i-1234567890abcdef0",
      "type": "string"
    }
  },
  "resources": [
    {
      "mode": "managed",
      "type": "aws_instance",
      "name": "web",
      "provider": "provider[\"registry.terraform.io/hashicorp/aws\"]",
      "instances": [
        {
          "schema_version": 1,
          "attributes": {
            "id": "i-1234567890abcdef0",
            "instance_type": "t3.micro",
            "private_ip": "10.0.1.42"
          },
          "dependencies": [
            "aws_subnet.main"
          ]
        }
      ]
    }
  ]
}
```

Key fields to recognize on the exam:
- **`serial`:** A monotonically increasing integer that increments on every state write. It versions snapshots and guards against pushing stale state (remember from Objective 2: `serial` is **NOT** the locking mechanism).
- **`lineage`:** A unique UUID generated when the state is first created. It identifies the state's ancestry so Terraform refuses to accidentally overwrite one workspace's state with an unrelated state file.
- **`outputs` & `resources[].instances[].attributes`:** Stored in **plaintext JSON**, even for variables/outputs marked `sensitive = true`.
- **`dependencies`:** Recorded resource addresses so Terraform knows the safe reverse order during `terraform destroy`.

### 6a.5: Hands-On Lab: Inspecting Local State and Plaintext Secrets

**Runnable example:** [`examples/06a-local-state-secrets/`](./examples/06a-local-state-secrets/) (`✅ validated (fmt+validate, Terraform 1.15.8)`, `▶️ executed locally (Terraform 1.15.8)`).

Open [`main.tf`](./examples/06a-local-state-secrets/main.tf). It creates a `random_password` and exports it with `sensitive = true`.

**Steps:**

1. Run the first apply:
   ```bash
   cd examples/06a-local-state-secrets
   terraform init
   terraform apply -auto-approve
   ```
   Notice `generated_password = <sensitive>` in the terminal, and check `ls -la`: `terraform.tfstate` exists (with `serial: 1`), and `terraform.tfstate.backup` does **not** exist yet!
2. Inspect `terraform.tfstate`:
   ```bash
   grep -E '"serial"|"lineage"|"result"' terraform.tfstate
   ```
   Your 16-character password is right there in plain text!
3. Run `terraform apply -auto-approve` a second time with no changes: `serial` stays `1` because nothing changed.
4. Now change `length = 16` to `length = 20` and run `terraform apply -auto-approve`. Now `serial` bumps and `terraform.tfstate.backup` appears holding the previous snapshot! Revert `length` back to `16` and clean up:
   ```bash
   terraform destroy -auto-approve
   ```

### 6a.6: Mini-Quiz: Local Backend

#### Question O6-MQ01 (`6a` | `true-false`)
True or False: The `local` backend provides shared state locking across multiple team members' machines.

#### Question O6-MQ02 (`6a` | `single`)
What is the purpose of the `lineage` field inside `terraform.tfstate`?
- A. It counts how many times `terraform apply` has succeeded.
- B. It uniquely identifies the state's history to prevent accidentally overwriting one configuration's state with an unrelated state file.
- C. It records the exact Terraform CLI version that wrote the file.
- D. It stores the username of the last engineer who ran `apply`.

#### Question O6-MQ03 (`6a` | `true-false`)
True or False: Marking an output `sensitive = true` encrypts its value inside `terraform.tfstate` when using the `local` backend.

<details>
<summary>Show Answers (6a Mini-Quiz)</summary>

- **O6-MQ01: False**
  - **Explanation:** The `local` backend locks state on a single machine via OS system APIs, so two terminals on the same laptop will not collide. However, it has **no shared locking** across separate laptops or CI runners, which is why teams must use a remote backend.
  - **Source:** [Backend Type: local (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/local)

- **O6-MQ02: B (Uniquely identifies the state's history)**
  - **Explanation:** `lineage` is a permanent UUID created with the very first state snapshot. If someone tries to push an unrelated state file, Terraform sees the `lineage` mismatch and blocks the overwrite. The counter is `serial` (**A**), the CLI version is `terraform_version` (**C**), and Terraform does not track usernames in `lineage` (**D**).
  - **Source:** [State Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state)

- **O6-MQ03: False**
  - **Explanation:** `sensitive = true` only hides the value from CLI and UI display. Inside `terraform.tfstate`, the value is still stored in plain-text JSON.
  - **Source:** [Manage Sensitive Data (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data)

</details>

---

## Objective 6b: Describe state locking

*Primary sources: [State Locking (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/locking), [Backend Type: s3 (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/s3)*

### 6b.1: The Concurrency Nightmare (Why Locking Exists)

Picture two engineers, Alice and Bob, both deploying to the same AWS account at 3:00 p.m.:
1. Both read the same remote state showing 1 server (`serial = 10`).
2. Alice runs `terraform apply`, creates Server B, and writes state (`serial = 11`, containing Original + Server B).
3. Two seconds later, Bob's `terraform apply` finishes creating Server C and writes his state (`serial = 11`, containing Original + Server C), **silently wiping out Alice's entry**.
4. Now three servers exist in AWS, but Terraform only knows about two. Server B is **orphaned** (still costing money, never patched, never destroyed).

**State locking** eliminates this race condition by acting like a single bathroom key at a coffee shop: only one operation can hold the lock at a time. While Alice holds the lock, Bob gets `Error acquiring the state lock` and waits until Alice finishes and releases it.

> **Important exam fact:** Terraform acquires a state lock automatically for **every operation that writes or refreshes state**, including **`terraform plan`**, `terraform apply`, `terraform destroy`, and `terraform state mv/rm/push`. Multiple `terraform plan` runs on a locking backend will **NOT** run concurrently unless `-lock=false` is explicitly passed!

### 6b.2: Lock Control Flags and `force-unlock`

- **`-lock-timeout=10m`:** Tells Terraform to keep retrying to acquire the lock for up to 10 minutes instead of failing immediately. Super useful in busy CI pipelines!
- **`-lock=false`:** Disables state locking for one command. **Dangerous** for `apply`/`destroy`; use only for emergency read-only inspection if you accept the risk of stale reads.
- **`terraform force-unlock <LOCK_ID>`:** Manually clears a stuck lock (for example, if a CI runner lost power mid-apply and died before releasing the lock). **Safety warning:** Never run `force-unlock` until you are 100% certain the other Terraform process is genuinely dead, or you will reintroduce the exact race condition locking prevents!

### 6b.3: S3-Native State Locking (`use_lockfile = true`) vs Deprecated `dynamodb_table`

In Terraform 1.10+ and the **Terraform 1.12 exam baseline**, the `s3` backend supports **S3-native state locking** via `use_lockfile = true`. When enabled, Terraform uses S3 conditional writes (`If-None-Match`) to create a temporary `.tflock` file right next to your state object in the same S3 bucket, with **no extra AWS service to build or pay for**.

> **Deprecated pattern (recognise and avoid):** Older tutorials and Terraform Associate 003 guides taught `dynamodb_table = "terraform-locks"` (requiring a separate DynamoDB table with partition key `LockID`). In **Terraform 1.12**, configuring `dynamodb_table` triggers a **deprecation warning** recommending `use_lockfile = true`.

*Cloud snippet (`🧪 syntax-only` | Provider/Backend: AWS `s3` | Auth: AWS IAM credentials with S3 read/write/delete permissions | Cost: pennies/month for S3 storage | Cleanup: empty and delete bucket after destroying managed resources)*

```hcl
terraform {
  required_version = ">= 1.12.0"

  backend "s3" {
    bucket       = "my-org-terraform-state"
    key          = "prod/app/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true # Encrypts the state object at rest in S3
    use_lockfile = true # S3-native locking (Terraform 1.10+, standard in 1.12)
  }
}
```

| Dimension | S3 `use_lockfile = true` (Current, 1.10+ / 1.12 Baseline) | S3 `dynamodb_table` (**Deprecated** in 1.12) |
|---|---|---|
| **Extra AWS service required?** | **No** (uses the same S3 bucket) | Yes (requires provisioning a separate DynamoDB table with `LockID` string primary key) |
| **How the lock works** | S3 conditional writes create/delete a `.tflock` object alongside the state file | Conditional `PutItem` / `DeleteItem` rows in DynamoDB |
| **Terraform 1.12 CLI status** | Recommended standard | Emits deprecation warning pointing to `use_lockfile` |
| **Enabled automatically on S3?** | No, opt-in (`use_lockfile = true` must be set) | No, opt-in (`dynamodb_table` had to be set) |
| **IAM permissions needed** | S3 bucket object permissions (`GetObject`, `PutObject`, `DeleteObject`) | S3 permissions PLUS DynamoDB (`GetItem`, `PutItem`, `DeleteItem`) |

**Shared locking support across common backends:**
- **`s3` (with `use_lockfile = true`):** Shared locking via S3 `.tflock` object.
- **`gcs` (Google Cloud Storage):** Built-in shared locking via object generation/preconditions.
- **`azurerm` (Azure Blob Storage):** Built-in shared locking via Blob leases.
- **`consul`:** Built-in shared locking via Consul sessions.
- **HCP Terraform (`cloud` block):** Built-in shared locking automatically managed by the platform.
- **`local`:** Single-machine OS system-API locking ONLY (NOT shared across machines).

### 6b.4: Mini-Quiz: State Locking

#### Question O6-MQ04 (`6b` | `true-false`)
True or False: State locking is automatically enabled on the `s3` backend without adding any locking argument to the `backend "s3"` block.

#### Question O6-MQ05 (`6b` | `single`)
In Terraform 1.12, which `backend "s3"` argument enables S3-native state locking without provisioning an additional AWS service?
- A. `dynamodb_table = "terraform-locks"`
- B. `use_lockfile = true`
- C. `lock = true`
- D. `enable_versioning = true`

#### Question O6-MQ06 (`6b` | `multi(3)`)
Which THREE remote backends support shared state locking across a distributed team? (Select THREE)
- A. `local`
- B. `s3` configured with `use_lockfile = true`
- C. `gcs`
- D. `azurerm`
- E. `http` without a configured `lock_address`

<details>
<summary>Show Answers (6b Mini-Quiz)</summary>

- **O6-MQ04: False**
  - **Explanation:** Locking on the `s3` backend is opt-in. You must set `use_lockfile = true` (the Terraform 1.10+/1.12 native locking option) inside `backend "s3"` for Terraform to lock state in S3. (The older `dynamodb_table` setting is deprecated in Terraform 1.12.)
  - **Source:** [Backend Type: s3 (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/s3)

- **O6-MQ05: B (`use_lockfile = true`)**
  - **Explanation:** `use_lockfile = true` stores a `.tflock` lock file right inside your S3 bucket using conditional writes. `dynamodb_table` (**A**) is deprecated in Terraform 1.12 and requires a separate DynamoDB table, `lock = true` (**C**) is not a valid `backend "s3"` argument, and bucket versioning (**D**) is for state history recovery rather than locking.
  - **Source:** [Backend Type: s3 (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/s3)

- **O6-MQ06: B, C, D**
  - **Explanation:** `s3` with `use_lockfile = true` (**B**), `gcs` (**C**), and `azurerm` (**D**) all provide shared team state locking. The `local` backend (**A**) only uses single-machine OS locking, and an `http` backend without `lock_address`/`unlock_address` (**E**) does not lock state.
  - **Source:** [State Locking (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/locking)

</details>

---

## Objective 6c: Configure remote state using the backend block

*Primary sources: [Backend Configuration (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend), [The `terraform_remote_state` Data Source (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/remote-state-data)*

### 6c.1: The Golden Rule of `backend` Blocks (No Variables!)

Try putting `bucket = var.state_bucket` inside a `backend "s3"` block and Terraform will immediately complain. **Backend blocks cannot reference input variables, `locals`, data sources, or resources.** Every value inside `backend {}` must be a static constant literal.

Why? Think about the order of events: `terraform init` configures the backend **first**, before Terraform loads state or evaluates any variables or expressions.

### 6c.2: Partial Backend Configuration (`-backend-config`)

If you cannot use `var.bucket_name` inside `backend "s3"`, how do you reuse the same `.tf` code across `dev`, `staging`, and `prod` buckets? Use **partial configuration**: leave environment-specific arguments empty in `main.tf` and supply them at `terraform init` time via `-backend-config`:

```hcl
# main.tf
terraform {
  backend "s3" {
    # Environment-specific bucket, key, and region supplied at init time
    encrypt      = true
    use_lockfile = true
  }
}
```

Create an environment file (by convention named `*.s3.tfbackend`, for example `prod.s3.tfbackend`):

```hcl
bucket = "my-org-state-prod"
key    = "prod/network/terraform.tfstate"
region = "us-east-1"
```

Then pass it to `init` (either as a file or individual `KEY=VALUE` flags):

```bash
# Option 1: From a file
terraform init -backend-config=prod.s3.tfbackend

# Option 2: Inline key=value pairs
terraform init \
  -backend-config="bucket=my-org-state-prod" \
  -backend-config="key=prod/network/terraform.tfstate" \
  -backend-config="region=us-east-1"
```

### 6c.3: Migrating vs Reconfiguring Backends (and `errored.tfstate`)

When you add a remote `backend` block to a project that already has a local `terraform.tfstate` and run `terraform init`, Terraform asks: *"Do you want to copy existing state to the new backend?"*

- **Answering `yes` (or passing `terraform init -migrate-state`):** Copies your existing state into the new remote backend so Terraform keeps managing all existing resources seamlessly.
- **Answering `no`:** Leaves your old local `terraform.tfstate` **untouched on disk** (it does NOT delete it!) and initializes the new remote backend with a brand-new empty state.
- **Passing `terraform init -reconfigure`:** Tells Terraform to ignore any prior saved backend configuration and connect freshly to the new backend **without** migrating state.
- **No more local `terraform.tfstate`:** Once migrated to a remote backend, Terraform reads and writes state in memory directly to the remote store. **One safety exception:** if a network glitch stops Terraform from writing the updated state back to S3 at the end of `apply`, Terraform saves an emergency local recovery file called **`errored.tfstate`** so your changes are not lost. After fixing network access, inspect and recover with `terraform state push errored.tfstate`.

### 6c.4: `cloud` Block vs `backend` Block (Mutually Exclusive)

A configuration can use **either** a `cloud {}` block (for HCP Terraform / Terraform Enterprise, covered in [Objective 8](./08-Hcp-Terraform-1.md)) **or** a `backend "<type>" {}` block (for S3, GCS, Azure, local, etc.), **NEVER both at the same time**. Defining both causes `terraform init` to error immediately.

### 6c.5: Sharing Outputs Across Stacks with `terraform_remote_state`

What if your networking team manages VPCs in one Terraform configuration (State File A) and your application team deploys servers in a separate configuration (State File B) that needs the VPC ID?

The built-in **`terraform_remote_state`** data source reads the **root module `output` values** from another configuration's state file:

*Cloud snippet (`🧪 syntax-only` | Backend: AWS `s3` | Auth: AWS IAM read access to target S3 bucket | Cost: S3 GET requests | Cleanup: none, read-only data source)*

```hcl
data "terraform_remote_state" "network" {
  backend = "s3"

  config = {
    bucket = "my-org-terraform-state"
    key    = "prod/network/terraform.tfstate"
    region = "us-east-1"
  }
}

resource "aws_instance" "app" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"
  subnet_id     = data.terraform_remote_state.network.outputs.public_subnet_id
}
```

> **CRITICAL SECURITY CAVEAT (High-Value Exam Point!):**
> Even though `terraform_remote_state` only exposes `outputs.*` in HCL, under the hood it **downloads the entire remote state snapshot**! That means any user or CI job using `terraform_remote_state` must be granted read access to the entire state file (including any secrets stored in that state).
>
> **HashiCorp's recommended alternatives:**
> 1. In HCP Terraform / Terraform Enterprise, prefer the **`tfe_outputs`** data source (reads only workspace outputs via API without granting full state-file access).
> 2. Outside HCP Terraform, explicitly publish shared values to a dedicated configuration store (like AWS SSM Parameter Store, Consul, or DNS) and read them with regular data sources.

### 6c.6: Hands-On Lab: Simulating Backend State Migration Locally

**Runnable example:** [`examples/06c-backend-migration-local/`](./examples/06c-backend-migration-local/) (`✅ validated (fmt+validate, Terraform 1.15.8)`, `▶️ executed locally (Terraform 1.15.8)`).

Open [`main.tf`](./examples/06c-backend-migration-local/main.tf) to simulate migrating from default local state (`./terraform.tfstate`) to a separate backend path (`./remote-state/terraform.tfstate`).

**Steps:**

1. Initialize and apply using the default local backend:
   ```bash
   cd examples/06c-backend-migration-local
   terraform init
   terraform apply -auto-approve
   ls terraform.tfstate
   ```
2. Uncomment the `backend "local" { path = "remote-state/terraform.tfstate" }` block inside `main.tf` and run:
   ```bash
   terraform init -migrate-state
   ```
   Terraform detects the pre-existing state and migrates it into `remote-state/terraform.tfstate`!
3. Run `terraform plan` and confirm Terraform reports `No changes` against the migrated state.
4. Clean up (`terraform destroy -auto-approve`, re-comment the `backend` block, and remove `remote-state/`).

### 6c.7: Mini-Quiz: Configuring Remote State

#### Question O6-MQ07 (`6c` | `true-false`)
True or False: A `backend` block inside `terraform {}` can reference input variables declared in the same root module.

#### Question O6-MQ08 (`6c` | `single`)
Which command migrates an existing local state file into a newly configured `s3` backend automatically?
- A. `terraform apply -migrate-state`
- B. `terraform init -migrate-state`
- C. `terraform plan -reconfigure`
- D. `terraform state migrate`

#### Question O6-MQ09 (`6c` | `multi(2)`)
Which TWO methods are valid ways to supply omitted backend arguments during partial backend configuration? (Select TWO)
- A. Referencing `var.*` expressions inside the `backend` block
- B. Passing `-backend-config=<PATH>` pointing to a `.tfbackend` file during `terraform init`
- C. Passing `-backend-config="KEY=VALUE"` flags during `terraform init`
- D. Setting environment variables named `TF_BACKEND_BUCKET`

<details>
<summary>Show Answers (6c Mini-Quiz)</summary>

- **O6-MQ07: False**
  - **Explanation:** Backend blocks are evaluated at the start of `terraform init`, before input variables or locals exist. Every value inside a `backend` block must be a static literal or provided via partial configuration (`-backend-config`).
  - **Source:** [Backend Configuration (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend)

- **O6-MQ08: B (`terraform init -migrate-state`)**
  - **Explanation:** State migration happens during `terraform init` using the `-migrate-state` flag. Neither `apply -migrate-state` (**A**), `plan -reconfigure` (**C**), nor `state migrate` (**D**) is a valid command for migrating backends.
  - **Source:** [Command: init (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/init#backend-initialization)

- **O6-MQ09: B, C**
  - **Explanation:** Partial backend configuration accepts either a file via `-backend-config=prod.s3.tfbackend` (**B**) or inline pairs via `-backend-config="bucket=..."` (**C**). Variables inside `backend {}` (**A**) are forbidden, and Terraform Core does not read `TF_BACKEND_*` environment variables (**D**).
  - **Source:** [Partial Backend Configuration (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend#partial-configuration)

</details>

---

## Objective 6d: Manage resource drift and Terraform state

*Primary sources: [State Refactoring (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/refactoring), [Removed Block (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/resources/syntax#removing-resources), [State CLI Commands (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state)*

### 6d.1: Detecting and Resolving Resource Drift

**Drift** happens whenever real-world infrastructure changes outside Terraform (a teammate tweaks a firewall port in the AWS Console, an autoscaler changes instance count, or someone deletes a resource manually).

The modern, safe drift workflow uses **`-refresh-only`**:

1. **Inspect drift safely:** Run `terraform plan -refresh-only`. Terraform queries real infrastructure, compares it to state, and previews what would change **in the state file only** without touching any real infrastructure.
2. **Sync state (optional):** Run `terraform apply -refresh-only` to accept those real-world observations into state (still modifies **zero** real infrastructure!).
3. **Decide how to resolve drift:**
   - **Keep the manual change:** Update your `.tf` files to match reality, then run `terraform plan` / `terraform apply` until the plan is clean.
   - **Revert the manual change:** Run a normal `terraform apply` so Terraform pushes your `.tf` configuration back onto the cloud resource (or recreates a deleted resource).

> **Deprecated pattern (recognise and avoid):** `terraform refresh` updates the state file **immediately with zero preview or confirmation prompt**. Always prefer `terraform plan -refresh-only` followed by `terraform apply -refresh-only`.

### 6d.2: `terraform state` CLI Commands (Risks & Recovery Guide)

Never open `terraform.tfstate` in a text editor and edit JSON by hand! When you must inspect or surgically modify state, use `terraform state` subcommands, and know the exact risk and recovery path for each one:

| Command | What It Does | Risk Level | Risk & Recovery Guidance |
|---|---|---|---|
| `terraform state list [filter]` | Lists all resource addresses tracked in state | **Safe (read-only)** | No state mutation; safe anytime. |
| `terraform state show <addr>` | Displays all recorded attributes of one resource | **Safe (read-only)** | May print sensitive attribute values to your terminal! Avoid pasting output into public tickets. |
| `terraform state pull` | Downloads remote state JSON to stdout | **Safe (read-only)** | Output contains plaintext secrets; never commit redirected `.json` backups to Git. Use before risky state edits as a manual backup! |
| `terraform state mv <src> <dst>` | Moves/renames a resource address in state without recreating real infra | **Medium (mutates state)** | Imperative (not in Git PR review); typo in destination can mis-map a resource. **Recovery:** Move it back with reverse `state mv` or restore from remote state versioning / pre-edit `state pull` backup. Prefer declarative `moved` blocks! |
| `terraform state rm <addr>` | Deletes a resource from state **without destroying** the real cloud object | **Medium-High (mutates state)** | Orphans the real cloud resource (it keeps running and billing). If you keep the `resource` block in `.tf`, the next `apply` will try to create a duplicate! **Recovery:** Re-import the resource (`import` block or `terraform import`) or restore prior state backup. Prefer declarative `removed` blocks! |
| `terraform state push <file>` | Uploads a local state file, overwriting remote state | **Extreme (overwrites entire state)** | Can wipe out teammates' recent applies if `-force` is misused. Terraform checks `lineage` and `serial` by default to guard against stale pushes. **Recovery:** Always run `terraform state pull > backup.tfstate` first, enable backend versioning (e.g., S3 bucket versioning), and almost never use `-force`. |

### 6d.3: Declarative Refactoring: `moved` Blocks (1.1+) and `removed` Blocks (1.7+)

Modern Terraform replaces imperative `state mv` and `state rm` commands with **declarative configuration blocks** that live in Git, show up in `terraform plan` pull-request reviews, and run automatically in CI/CD pipelines.

#### 1. `moved` Block (Terraform 1.1+): Rename or Move Without Destroying

```hcl
moved {
  from = aws_instance.old_web
  to   = module.web.aws_instance.server
}
```

#### `terraform state mv` vs `moved` Block

| Dimension | `terraform state mv` (CLI Command) | `moved {}` Block (Terraform 1.1+) |
|---|---|---|
| **Style** | Imperative one-off CLI command | Declarative HCL block in `.tf` files |
| **Version-controlled & PR-reviewable?** | No (happens directly against state) | **Yes** (reviewed alongside the code rename) |
| **Works in automated CI / HCP Terraform?** | Hard (requires manual CLI intervention) | **Yes** (executes smoothly during `plan`/`apply`) |
| **Cross-state moves?** | Supports `-state-out` for separate state files | Same state / configuration only |
| **When to keep vs delete** | Runs once immediately | Can stay in config safely (idempotent) or be removed once all environments have applied |

#### 2. `removed` Block (Terraform 1.7+): Stop Tracking Without Destroying

Suppose you want to hand off an S3 bucket or database to another team's Terraform workspace without deleting the live resource. Delete the `resource` block from your `.tf` file and add a `removed` block with `lifecycle { destroy = false }`:

```hcl
removed {
  from = aws_s3_bucket.handed_off_bucket

  lifecycle {
    destroy = false # Stops tracking in state WITHOUT deleting the real bucket!
  }
}
```

> **Watch the default!** Inside a `removed` block, `lifecycle { destroy = true }` is the default if you omit `destroy = false`. Setting `destroy = false` is what makes `removed` behave like `terraform state rm` (forget without destroying).

#### `terraform state rm` vs `removed` Block

| Dimension | `terraform state rm` (CLI Command) | `removed {}` Block (Terraform 1.7+) |
|---|---|---|
| **Style** | Imperative CLI command (modifies state immediately) | Declarative HCL block executed during `plan` and `apply` |
| **Destroys real-world infrastructure?** | Never (always forgets from state only) | Depends on `lifecycle.destroy`: `destroy = false` forgets only; `destroy = true` (default) destroys |
| **Visible in `terraform plan`?** | No (no preview step) | **Yes** (shows `# <addr> will no longer be managed by Terraform, but will not be destroyed`) |
| **Version-controlled & CI-friendly?** | No | **Yes** (auditable in Git and safe for HCP Terraform VCS runs) |
| **Also works with `import`?** | Separate CLI workflow | Pairs cleanly with `import` blocks (1.5+) for full declarative hand-offs across stacks |

*(Note: Bringing existing brownfield resources INTO state using `import` blocks [1.5+] and the supported `terraform import` CLI command is covered in full detail in [Objective 7a](./07-Maintain-infrastructure-with-terraform.md#objective-7a-import-existing-infrastructure-into-your-terraform-workspace).)*

### 6d.4: Hands-On Lab: Drift Detection, `moved`, and `removed` Blocks

**Runnable example:** [`examples/06d-drift-moved-removed/`](./examples/06d-drift-moved-removed/) (`✅ validated (fmt+validate, Terraform 1.15.8)`, `▶️ executed locally (Terraform 1.15.8)`).

Inspect [`main.tf`](./examples/06d-drift-moved-removed/main.tf) to practice drift detection (`-refresh-only`), `state list`/`show`, `moved`, and `removed` (`destroy = false`) on your laptop.

**Steps:**

1. Initialize and apply:
   ```bash
   cd examples/06d-drift-moved-removed
   terraform init
   terraform apply -auto-approve
   ```
2. Inspect state:
   ```bash
   terraform state list
   terraform state show local_file.config
   ```
3. **Simulate drift:** delete `config.txt` manually and preview state sync:
   ```bash
   rm config.txt
   terraform plan -refresh-only
   terraform apply -refresh-only -auto-approve
   ```
   `local_file.config` is removed from state because it disappeared on disk. Now run `terraform apply -auto-approve` to recreate `config.txt`.
4. **Practice `moved`:** rename `resource "local_file" "config"` to `resource "local_file" "app_config"` (and update `output "managed_files"`), uncomment the `moved` block in `main.tf`, and run `terraform plan`. Notice Terraform says `local_file.config has moved to local_file.app_config` with **0 to add, 0 to destroy**!
5. **Practice `removed` (`destroy = false`):** delete `resource "local_file" "legacy_note"` (and remove it from `output "managed_files"`), uncomment the `removed` block, and run `terraform apply -auto-approve`. Confirm `terraform state list` no longer lists `legacy_note`, while `ls legacy-note.txt` proves the file is still safely on disk!
6. Clean up (`terraform destroy -auto-approve`, remove `legacy-note.txt`, and restore `main.tf` if needed).

### 6d.5: Mini-Quiz: Drift and State Refactoring

#### Question O6-MQ10 (`6d` | `true-false`)
True or False: `terraform apply -refresh-only` modifies both the state file and the real-world cloud infrastructure to fix drift.

#### Question O6-MQ11 (`6d` | `single`)
Which command prints the resource addresses of every object currently tracked in the state file?
- A. `terraform show`
- B. `terraform state list`
- C. `terraform plan`
- D. `terraform output`

#### Question O6-MQ12 (`6d` | `multi(2)`)
Which TWO approaches safely rename a resource address in Terraform state without destroying and recreating the underlying cloud infrastructure? (Select TWO)
- A. `terraform state mv`
- B. A `moved` block in configuration
- C. Running `terraform destroy` followed by `terraform apply`
- D. Manually editing `terraform.tfstate` in a text editor

<details>
<summary>Show Answers (6d Mini-Quiz)</summary>

- **O6-MQ10: False**
  - **Explanation:** `-refresh-only` NEVER changes real infrastructure; it only updates the state file to match what currently exists in the real world.
  - **Source:** [Command: apply (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/apply#planning-modes)

- **O6-MQ11: B (`terraform state list`)**
  - **Explanation:** `terraform state list` prints a clean list of every resource address tracked in state (such as `module.vpc.aws_subnet.public[0]`). `terraform show` (**A**) dumps every attribute of every resource, `plan` (**C**) computes diffs, and `output` (**D**) prints root outputs only.
  - **Source:** [Command: state list (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state/list)

- **O6-MQ12: A, B**
  - **Explanation:** Both `terraform state mv` (**A**) and declarative `moved` blocks (**B**, preferred for Git review and CI) rename state entries without touching real infrastructure. Destroying and recreating (**C**) causes downtime/data loss, and hand-editing JSON state (**D**) risks corrupting state.
  - **Source:** [State Refactoring (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/refactoring)

</details>

---

## How HashiCorp Can Test This

Master these eight Objective 6 exam traps:

1. **S3 locking in Terraform 1.12 = `use_lockfile = true`:** Treat `dynamodb_table` as **deprecated** (recognise and avoid). S3 locking is still opt-in, not automatic.
2. **Local backend locking nuance:** `local` locks on a single host via OS system APIs, **not** across multiple machines or engineers.
3. **`terraform plan` DOES lock state by default:** Multiple `terraform plan` runs against a locking backend will block/fail unless `-lock=false` is passed.
4. **No variables in `backend {}`:** Use partial configuration (`-backend-config=file` or `-backend-config="key=value"`) during `terraform init`.
5. **`cloud` block vs `backend` block:** Mutually exclusive; using both errors on `init`.
6. **Answering `no` to migration does NOT delete local state:** It leaves local `terraform.tfstate` untouched on disk and starts the new remote backend empty.
7. **`terraform_remote_state` security trap:** It only exposes `outputs`, **but requires read permission to the entire remote state snapshot** (including secrets). Prefer `tfe_outputs` in HCP Terraform or external parameter stores.
8. **`moved` (1.1+) vs `removed` (1.7+):** `moved` replaces `state mv` (renaming without recreating); `removed` with `lifecycle { destroy = false }` replaces `state rm` (forgetting from state without destroying).

---

## Objective 6 Quiz: Terraform State Management

*These are original certification-style practice questions aligned to Terraform 1.12. Record your answers for all 30 questions (`O6-Q01` to `O6-Q30`) before opening the answer key.*

#### Question O6-Q01 (`6a` | `true-false`)
True or False: The default `local` backend provides reliable shared state locking across multiple engineers' workstations.

#### Question O6-Q02 (`6c` | `single`)
You have an existing Terraform project using the `local` backend and add a `backend "s3"` block configured with `use_lockfile = true`. Which command initializes the new backend and migrates your existing local state automatically?
- A. `terraform apply`
- B. `terraform init -migrate-state`
- C. `terraform plan -reconfigure`
- D. `terraform state push`

#### Question O6-Q03 (`6a` | `multi(3)`)
Which THREE items are stored directly inside a `terraform.tfstate` file? (Select THREE)
- A. The `serial` integer
- B. The `lineage` UUID
- C. The compiled provider plugin binaries
- D. Managed resource attribute values (including sensitive values in plaintext)
- E. The `.tf` configuration source files

#### Question O6-Q04 (`6c` | `true-false`)
True or False: A `backend "s3"` block inside `terraform {}` can reference `var.bucket_name` to dynamically choose the S3 state bucket.

#### Question O6-Q05 (`6b` | `single`)
What is the primary reason teams enable shared state locking on a remote backend?
- A. To encrypt the state file at rest
- B. To eliminate the need for `terraform init`
- C. To prevent concurrent state-modifying operations from overwriting and corrupting the state file
- D. To enable remote execution of `terraform apply`

#### Question O6-Q06 (`6c` | `single`)
You have an existing local `terraform.tfstate` containing managed resources. You add a `backend "s3"` block, run `terraform init`, and type `no` when asked whether to copy existing state to the new backend. What happens?
- A. Terraform encrypts and deletes the local `terraform.tfstate` file.
- B. The local `terraform.tfstate` remains untouched on disk, and the new S3 backend starts with an empty state.
- C. Terraform copies the local state to S3 anyway.
- D. `terraform init` aborts without initializing the S3 backend.

#### Question O6-Q07 (`6d` | `true-false`)
True or False: `terraform apply -refresh-only` modifies cloud infrastructure to match your `.tf` configuration when drift is detected.

#### Question O6-Q08 (`6d` | `single`)
Which command is the safest way to preview what changes Terraform would make to the state file due to manual out-of-band cloud modifications?
- A. `terraform refresh`
- B. `terraform plan -refresh-only`
- C. `terraform apply -auto-approve`
- D. `terraform state pull`

#### Question O6-Q09 (`6b` | `multi(3)`)
Which THREE backends support shared team state locking? (Select THREE)
- A. `local`
- B. `s3` with `use_lockfile = true`
- C. `gcs`
- D. `azurerm`
- E. `http` without a configured `lock_address`

#### Question O6-Q10 (`6c` | `true-false`)
True or False: When using a remote backend such as S3, Terraform writes a fresh `terraform.tfstate` copy to your local working directory after every successful `terraform apply`.

#### Question O6-Q11 (`6d` | `single`)
What is the purpose of a `moved` block in Terraform configuration?
- A. It migrates cloud resources from one AWS region to another.
- B. It declaratively updates a resource's address in state without destroying and recreating the real resource.
- C. It copies a local state file to an S3 backend.
- D. It acquires an exclusive state lock during refactoring.

#### Question O6-Q12 (`6d` | `single`)
An EC2 instance managed by Terraform is manually terminated in the AWS Console. What will `terraform plan` propose on the next run?
- A. No changes, because Terraform silently removes missing resources from configuration.
- B. Creating a new EC2 instance to bring reality back in line with configuration.
- C. An immediate state-corruption error requiring `terraform state push`.
- D. Running `terraform import` automatically.

#### Question O6-Q13 (`6d` | `true-false`)
True or False: Running `terraform state rm aws_instance.web` destroys the real EC2 instance before removing it from state.

#### Question O6-Q14 (`6c` | `multi(2)`)
Which TWO options are valid methods for passing omitted arguments to a partial `backend` block? (Select TWO)
- A. `-backend-config="KEY=VALUE"` passed to `terraform init`
- B. `-backend-config=PATH` pointing to a `.tfbackend` file passed to `terraform init`
- C. Exporting `TF_BACKEND_BUCKET` as an environment variable
- D. Referencing `local.bucket_name` inside the `backend` block

#### Question O6-Q15 (`6d` | `single`)
What happens when you run `terraform state rm aws_instance.web`?
- A. Terraform destroys the EC2 instance in AWS and deletes it from state.
- B. Terraform removes `aws_instance.web` from the state file while leaving the real EC2 instance running in AWS.
- C. Terraform locks `aws_instance.web` with `prevent_destroy = true`.
- D. Terraform renames `aws_instance.web` inside the state file.

#### Question O6-Q16 (`6a` | `true-false`)
True or False: When using the `local` backend, `terraform.tfstate.backup` is a JSON snapshot of the prior local state that can be copied back to `terraform.tfstate` to recover from a bad local state write.

#### Question O6-Q17 (`6c` | `single`)
A Terraform configuration declares both a `cloud {}` block and a `backend "s3" {}` block inside `terraform {}`. What happens when you run `terraform init`?
- A. The `cloud` block takes precedence and `backend "s3"` is ignored.
- B. The `backend "s3"` block takes precedence and `cloud` is ignored.
- C. Terraform mirrors state to both HCP Terraform and S3 simultaneously.
- D. Terraform exits with an error because `cloud` and `backend` blocks are mutually exclusive.

#### Question O6-Q18 (`6b` | `true-false`)
True or False: State locking only blocks concurrent `terraform apply` runs, so multiple engineers can run `terraform plan` (with default flags) simultaneously against a locking backend without encountering lock errors.

#### Question O6-Q19 (`6d` | `single`)
You rename `resource "aws_instance" "old_name"` to `resource "aws_instance" "new_name"` in configuration and want Terraform to update state without recreating the running instance. Which approach is declarative and recommended in Terraform 1.12?
- A. Run `terraform state mv aws_instance.old_name aws_instance.new_name`.
- B. Add a `moved { from = aws_instance.old_name; to = aws_instance.new_name }` block to configuration.
- C. Edit `terraform.tfstate` manually in a text editor.
- D. Run `terraform destroy` followed by `terraform apply`.

#### Question O6-Q20 (`6a` | `multi(2)`)
Which TWO statements about Terraform state files are true? (Select TWO)
- A. State files should be committed directly to a public Git repository to enable collaboration.
- B. State files can contain sensitive resource attributes in plaintext.
- C. State files map Terraform configuration resource addresses to real-world resource IDs.
- D. The `local` backend automatically encrypts `terraform.tfstate` with AES-256.

#### Question O6-Q21 (`6b` | `scenario`)
A team upgrading to Terraform 1.12 sees a deprecation warning on `dynamodb_table = "tf-locks"` inside their `backend "s3"` block. What is HashiCorp's recommended replacement?
- A. Remove locking entirely because S3 locks automatically by default.
- B. Enable S3-native state locking with `use_lockfile = true` inside `backend "s3"`.
- C. Move the `dynamodb_table` setting into a `provider "aws"` block.
- D. Switch to `backend "local"` with `encrypt = true`.

#### Question O6-Q22 (`6b` | `command`)
A CI runner crashed mid-apply while holding a remote state lock, leaving subsequent runs blocked with `Error acquiring the state lock`. After confirming that the crashed CI job is completely terminated and no other run is active, which command clears the stale lock?
- A. `terraform state unlock <LOCK_ID>`
- B. `terraform force-unlock <LOCK_ID>`
- C. `terraform init -reconfigure`
- D. `terraform apply -unlock`

#### Question O6-Q23 (`6b` | `command`)
Two automated CI pipelines occasionally overlap on the same Terraform workspace. Rather than failing immediately on a lock conflict or disabling locking, how should you instruct Terraform to wait up to 5 minutes for the lock to clear?
- A. Pass `-lock=false` to `terraform apply`.
- B. Pass `-lock-timeout=5m` to `terraform plan` and `terraform apply`.
- C. Set `serial_timeout = "5m"` in the `backend` block.
- D. Run `terraform force-unlock` before every CI job.

#### Question O6-Q24 (`6c` | `scenario`)
Your application stack reads a VPC ID from a networking stack's S3 state file using `data "terraform_remote_state" "network"`. What is an important security implication of using `terraform_remote_state`?
- A. It exposes only outputs and automatically filters secrets out of the S3 bucket before download.
- B. The caller must have read access to the entire remote state snapshot (including any secrets stored in that state), even though HCL only exposes root `outputs`.
- C. It grants write access to modify the networking stack's state file.
- D. It can read child module outputs even if the networking root module did not export them.

#### Question O6-Q25 (`6c` | `troubleshoot`)
During `terraform apply` against an S3 backend, your VPN drops right as Terraform tries to upload the updated state. What does Terraform do to prevent losing track of the newly created resources?
- A. It automatically destroys all newly created resources to roll back.
- B. It writes a local emergency snapshot named `errored.tfstate` in your working directory so you can recover state (for example, via `terraform state push errored.tfstate`).
- C. It stores the state inside `.terraform.lock.hcl`.
- D. It discards the state changes silently.

#### Question O6-Q26 (`6c` | `compare`)
How does `terraform init -reconfigure` differ from `terraform init -migrate-state` when changing backend settings?
- A. `-reconfigure` copies existing state to the new backend, while `-migrate-state` deletes the old state.
- B. `-reconfigure` initializes the new backend cleanly without copying any existing state, whereas `-migrate-state` attempts to copy existing state into the new backend.
- C. `-reconfigure` only upgrades providers, while `-migrate-state` only downloads modules.
- D. Both flags behave identically.

#### Question O6-Q27 (`6d` | `code`)
You are handing off an S3 bucket (`aws_s3_bucket.shared`) to another team's Terraform repository. You remove the `resource` block from your `.tf` files and want Terraform 1.12 to drop the bucket from your state declaratively during `apply` **without** deleting the bucket in AWS. Which block should you add?
- A. `moved { from = aws_s3_bucket.shared; to = null }`
- B. `removed { from = aws_s3_bucket.shared; lifecycle { destroy = false } }`
- C. `removed { from = aws_s3_bucket.shared; lifecycle { prevent_destroy = true } }`
- D. `import { from = aws_s3_bucket.shared; destroy = false }`

#### Question O6-Q28 (`6d` | `true-false`)
True or False: In a Terraform 1.7+ `removed` block, if you set `lifecycle { destroy = true }` (or omit `destroy = false`), Terraform destroys the real-world resource in addition to removing it from state.

#### Question O6-Q29 (`6d` | `troubleshoot`)
Before uploading a local state file via `terraform state push`, which two metadata fields does Terraform inspect by default to protect you from accidentally overwriting newer or unrelated remote state?
- A. `version` and `terraform_version`
- B. `lineage` and `serial`
- C. `outputs` and `dependencies`
- D. `bucket` and `region`

#### Question O6-Q30 (`6a` | `true-false`)
True or False: After running `terraform apply` for the very first time in a brand-new working directory using the `local` backend, `terraform.tfstate.backup` is not created yet because there was no prior state file to back up.

<details>
<summary>Show Answers and Explanations (Objective 6 Quiz)</summary>

- **O6-Q01: False**
  - **Explanation:** The `local` backend uses OS system-API locking on a single machine only. It cannot coordinate locks across separate developer laptops or CI runners.
  - **Source:** [Backend Type: local (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/local)

- **O6-Q02: B (`terraform init -migrate-state`)**
  - **Explanation:** `terraform init -migrate-state` initializes the new S3 backend and copies your existing local state into it without prompting. `apply` (**A**) fails before re-initializing, `plan -reconfigure` (**C**) is invalid, and `state push` (**D**) is an emergency low-level command.
  - **Source:** [Command: init (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/init#backend-initialization)

- **O6-Q03: A, B, D**
  - **Explanation:** `terraform.tfstate` stores `serial` (**A**), `lineage` (**B**), and resource attribute values including plaintext secrets (**D**). Provider binaries (**C**) live in `.terraform/providers/`, and `.tf` source files (**E**) live in your working directory/Git.
  - **Source:** [State Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state)

- **O6-Q04: False**
  - **Explanation:** Variables, locals, and other expressions are forbidden inside `backend` blocks because `terraform init` configures the backend before any variables are evaluated. Use partial configuration (`-backend-config`) instead.
  - **Source:** [Backend Configuration (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend)

- **O6-Q05: C (Prevents concurrent state-modifying operations from corrupting state)**
  - **Explanation:** Locking ensures only one run modifies state at a time so teammates do not overwrite each other's updates and orphan resources. Encryption (**A**), skipping `init` (**B**), and remote execution (**D**) are unrelated to locking.
  - **Source:** [State Locking (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/locking)

- **O6-Q06: B (Local state stays untouched on disk; S3 backend starts empty)**
  - **Explanation:** Answering `no` simply declines to copy your local state into S3; it does **not** delete your local `terraform.tfstate` file (**A** is a common myth!). The new S3 backend initializes with an empty state.
  - **Source:** [Command: init (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/init#backend-initialization)

- **O6-Q07: False**
  - **Explanation:** `-refresh-only` only syncs the **state file** with real-world reality; it never modifies cloud resources.
  - **Source:** [Command: apply (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/apply#planning-modes)

- **O6-Q08: B (`terraform plan -refresh-only`)**
  - **Explanation:** `plan -refresh-only` shows a read-only preview of state changes needed to match reality without changing state or infrastructure. Deprecated `terraform refresh` (**A**) mutates state with zero preview, `apply -auto-approve` (**C**) changes real infrastructure immediately, and `state pull` (**D**) just prints existing state without refreshing.
  - **Source:** [Command: plan (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/plan#planning-modes)

- **O6-Q09: B, C, D**
  - **Explanation:** `s3` with `use_lockfile = true` (**B**), `gcs` (**C**), and `azurerm` (**D**) all support shared team locking. `local` (**A**) only locks on one machine, and `http` without `lock_address` (**E**) does not lock state.
  - **Source:** [State Locking (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/locking)

- **O6-Q10: False**
  - **Explanation:** With a remote backend, state is held in memory during operations and written directly to the remote store. (The only exception is an emergency `errored.tfstate` if the remote write fails.)
  - **Source:** [Remote State (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/remote)

- **O6-Q11: B (Declaratively renames a resource address in state without recreating it)**
  - **Explanation:** `moved` tells Terraform "this existing state entry now belongs to this new address in my `.tf` files," avoiding unnecessary destroy-and-recreate outages.
  - **Source:** [State Refactoring (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/refactoring)

- **O6-Q12: B (Proposes to recreate the EC2 instance)**
  - **Explanation:** During plan refresh, Terraform discovers the instance is gone in AWS while your `.tf` file still declares it, so Terraform proposes `+ create` to restore your desired state.
  - **Source:** [Manage Resource Drift](https://developer.hashicorp.com/terraform/tutorials/state/resource-drift)

- **O6-Q13: False**
  - **Explanation:** `terraform state rm` removes the tracking entry from state **only**; the real cloud resource continues running untouched.
  - **Source:** [Command: state rm (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state/rm)

- **O6-Q14: A, B**
  - **Explanation:** Partial backend config is supplied via `-backend-config="KEY=VALUE"` (**A**) or `-backend-config=PATH` (**B**) on `terraform init`. Neither `TF_BACKEND_*` (**C**) nor `locals` inside `backend {}` (**D**) works.
  - **Source:** [Partial Backend Configuration (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend#partial-configuration)

- **O6-Q15: B (Removes from state without destroying the real EC2 instance)**
  - **Explanation:** `state rm` makes Terraform "forget" the resource without touching AWS. Remember to also remove the `resource` block from `.tf` (or use a declarative `removed` block instead) so the next `apply` does not spin up a duplicate!
  - **Source:** [Command: state rm (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state/rm)

- **O6-Q16: True**
  - **Explanation:** Before modifying an existing local state file, the `local` backend copies the prior snapshot to `terraform.tfstate.backup`, giving you a one-step JSON rollback if needed.
  - **Source:** [Backend Type: local (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/local)

- **O6-Q17: D (Raises an error because they are mutually exclusive)**
  - **Explanation:** A Terraform configuration may have at most one state configuration block: either `cloud {}` OR `backend "<type>" {}`, never both.
  - **Source:** [Backend Configuration (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend)

- **O6-Q18: False**
  - **Explanation:** By default, `terraform plan` **does acquire a state lock** (so state cannot shift mid-refresh). Concurrent `plan` runs against a locking backend will block or error unless `-lock=false` is explicitly passed.
  - **Source:** [State Locking (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/locking)

- **O6-Q19: B (Add a `moved` block to configuration)**
  - **Explanation:** `moved` blocks (Terraform 1.1+) are declarative, version-controlled in Git, visible in `plan` reviews, and work cleanly in CI/CD. `state mv` (**A**) is imperative, manual JSON edits (**C**) are dangerous, and destroy/recreate (**D**) causes downtime.
  - **Source:** [State Refactoring (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/refactoring)

- **O6-Q20: B, C**
  - **Explanation:** State maps HCL addresses to real-world IDs (**C**) and stores resource attributes including sensitive values in plaintext (**B**). Never commit state to Git (**A**), and the `local` backend does not encrypt state (**D**).
  - **Source:** [State Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state)

- **O6-Q21: B (Enable S3-native locking with `use_lockfile = true`)**
  - **Explanation:** `use_lockfile = true` (Terraform 1.10+, standard in 1.12) replaces deprecated `dynamodb_table` with native S3 `.tflock` conditional writes. S3 does not lock automatically (**A**), `dynamodb_table` does not belong in `provider "aws"` (**C**), and `local` (**D**) breaks team collaboration.
  - **Source:** [Backend Type: s3 (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/s3)

- **O6-Q22: B (`terraform force-unlock <LOCK_ID>`)**
  - **Explanation:** `terraform force-unlock <LOCK_ID>` manually releases an abandoned lock after you verify no active run is still executing. The other commands (**A**, **D**) do not exist, and `-reconfigure` (**C**) does not clear a remote state lock.
  - **Source:** [Command: force-unlock (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/force-unlock)

- **O6-Q23: B (Pass `-lock-timeout=5m`)**
  - **Explanation:** `-lock-timeout=5m` keeps locking enabled while patiently retrying for up to 5 minutes until the first run finishes. Passing `-lock=false` (**A**) or running `force-unlock` automatically (**D**) causes state corruption, and `serial_timeout` (**C**) does not exist.
  - **Source:** [State Locking (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/locking)

- **O6-Q24: B (Requires read access to the entire remote state snapshot)**
  - **Explanation:** Although HCL only exposes `.outputs`, `terraform_remote_state` downloads the whole state JSON behind the scenes, exposing any secrets inside that state to the reader. That is why HashiCorp recommends `tfe_outputs` in HCP Terraform or publishing values to external stores like SSM Parameter Store.
  - **Source:** [The `terraform_remote_state` Data Source (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/remote-state-data)

- **O6-Q25: B (Writes a local `errored.tfstate` recovery file)**
  - **Explanation:** When a remote state write fails, Terraform dumps the in-memory state to `errored.tfstate` locally so you do not lose track of newly provisioned resources. Once connectivity returns, you inspect and recover carefully with `terraform state push errored.tfstate`.
  - **Source:** [Remote State (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/remote)

- **O6-Q26: B (`-reconfigure` skips migration; `-migrate-state` copies existing state)**
  - **Explanation:** Use `-migrate-state` when moving an active deployment to a new backend so your state comes along; use `-reconfigure` when you intentionally want to connect cleanly to a different backend without copying previous state.
  - **Source:** [Command: init (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/init#backend-initialization)

- **O6-Q27: B (`removed { from = aws_s3_bucket.shared; lifecycle { destroy = false } }`)**
  - **Explanation:** The `removed` block (Terraform 1.7+) with `lifecycle { destroy = false }` declaratively stops tracking the resource in state while leaving the actual S3 bucket intact in AWS. `moved` (**A**) cannot target `null`, `prevent_destroy` (**C**) is not valid inside `removed`, and `import` (**D**) brings resources into state rather than removing them.
  - **Source:** [Removing Resources (`removed` block, v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/resources/syntax#removing-resources)

- **O6-Q28: True**
  - **Explanation:** Inside a `removed` block, `destroy` defaults to `true`, meaning Terraform destroys the real infrastructure unless you explicitly set `lifecycle { destroy = false }` to forget it without destroying.
  - **Source:** [Removing Resources (`removed` block, v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/resources/syntax#removing-resources)

- **O6-Q29: B (`lineage` and `serial`)**
  - **Explanation:** `terraform state push` refuses to upload if the `lineage` UUID does not match (wrong workspace/state ancestry) or if the local `serial` is not higher than the remote `serial` (stale copy), protecting you from clobbering teammates' changes unless you dangerously pass `-force`.
  - **Source:** [Command: state push (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state/push)

- **O6-Q30: True**
  - **Explanation:** `terraform.tfstate.backup` is created only when the `local` backend overwrites an **already existing** `terraform.tfstate`. On the very first `apply`, there is no previous state to back up yet!
  - **Source:** [Backend Type: local (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/local)

</details>

---

## Quick Revision Summary

- **Local Backend (`6a`):** Default `terraform.tfstate` (plaintext JSON), `terraform.tfstate.backup` on subsequent writes, OS-level single-machine locking only (no shared team locking). Key fields: `serial` (version counter), `lineage` (ancestry UUID).
- **State Locking (`6b`):** Acquired automatically on `plan`, `apply`, `destroy`, and state writes. On S3 in Terraform 1.12, use **`use_lockfile = true`** (`dynamodb_table` is **deprecated**). Use `-lock-timeout=5m` to wait; avoid `-lock=false`; use `terraform force-unlock <ID>` only after confirming the previous run is dead.
- **Remote Backends (`6c`):** No variables in `backend {}`; use partial config (`-backend-config`). `cloud` and `backend` are mutually exclusive. `-migrate-state` copies state; `-reconfigure` starts fresh; typing `no` leaves local state intact. Failed remote writes save `errored.tfstate`. `terraform_remote_state` reads root outputs only, **but requires full state read access** (prefer `tfe_outputs` or external stores).
- **Drift & Refactoring (`6d`):** Detect drift safely with `plan -refresh-only` / `apply -refresh-only` (`terraform refresh` is deprecated). Prefer declarative **`moved`** blocks (1.1+) over `state mv` and **`removed`** blocks (`1.7+`, `lifecycle { destroy = false }`) over `state rm`. Never edit JSON state by hand.

---

## Official References

- [State Overview (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state)
- [Backend Configuration (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend)
- [Backend Type: local (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/local)
- [Backend Type: s3 (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/s3)
- [State Locking (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/locking)
- [The `terraform_remote_state` Data Source (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/remote-state-data)
- [State Refactoring (`moved`, Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/refactoring)
- [Removing Resources (`removed`, Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/resources/syntax#removing-resources)
- [Command: state (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state)

---

> **Checkpoint before you move on:** You just survived the most nerve-wracking chapter in Terraform operations! From here on out, whenever someone whispers *"maybe I'll just open `terraform.tfstate` in Notepad and tweak one line,"* you officially have permission to gently confiscate their keyboard and hand them a `moved` block instead.
>
> **Scored under 70% on this Objective 6 quiz?** Totally normal! State management packs a ton of subtle distinctions (`-migrate-state` vs `-reconfigure`, `plan` locking by default, `use_lockfile` vs deprecated `dynamodb_table`, and `removed { destroy = false }`). Even on my first run through Terraform state docs, I kept mixing up `-refresh-only` with `state rm` until I actually broke and fixed files locally. Take a breather, replay [`examples/06d-drift-moved-removed/`](./examples/06d-drift-moved-removed/) once more, and watch how cleanly the rules lock into place.

Next up: [Objective 7: Maintain infrastructure with Terraform](./07-Maintain-infrastructure-with-terraform.md)
