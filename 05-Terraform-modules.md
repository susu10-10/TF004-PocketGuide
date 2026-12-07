[← README](./README.md) | [← Previous: Objective 4 (Part 2)](./04-Terraform-configuration-part-2.md) | [Next, Objective 6: Terraform State Management →](./06-Terraform-state-management.md)

# Objective 5: Terraform modules

Up to this point, you have been writing all of your infrastructure inside a single folder. That works great when you are building one server or one lab. Now imagine your company launches five new microservices, and every single one needs the same VPC layout, security groups, load balancer, and monitoring alerts. Copy-pasting 300 lines of HCL five times means any security fix has to be edited in five places, and sooner or later someone forgets place #4.

**Modules** are Terraform's answer to copy-paste. Think of a module like a reusable blueprint or a function in programming: you package a group of related resources behind a clean set of inputs (`variables.tf`) and outputs (`outputs.tf`), test it once, and stamp out consistent copies across teams and environments.

Here is our roadmap for Objective 5:

- [Objective 5a: Explain how Terraform sources modules](#objective-5a-explain-how-terraform-sources-modules)
- [Objective 5b: Describe variable scope within modules](#objective-5b-describe-variable-scope-within-modules)
- [Objective 5c: Use modules in configuration](#objective-5c-use-modules-in-configuration)
- [Objective 5d: Manage module versions](#objective-5d-manage-module-versions)
- [How HashiCorp Can Test This](#how-hashicorp-can-test-this)
- [Objective 5 Quiz: Terraform Modules](#objective-5-quiz-terraform-modules)
- [Quick Revision Summary](#quick-revision-summary)
- [Official References](#official-references)

---

## Objective 5a: Explain how Terraform sources modules

*Primary sources: [Modules Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules), [Module Sources (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/sources), [Standard Module Structure (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/structure)*

### 5a.1: Root Modules vs Child Modules

Here is a fun fact that surprises beginners: **you have already been using modules since Objective 1.**

Every Terraform configuration has at least one module: the **root module**, which is simply the collection of `.tf` files in the directory where you run `terraform apply`. When your root module calls another folder or remote package using a `module` block, that called package becomes a **child module**. A child module can call its own child modules too, though HashiCorp recommends keeping module trees relatively flat so they remain easy to understand.

Why teams invest in modules:

- **Reusability:** Write your standard networking or web-tier pattern once and reuse it across `dev`, `staging`, and `prod`.
- **Encapsulation (Abstraction):** Hide twenty messy resource details behind four clear input variables.
- **Consistency & Guardrails:** Bake security defaults (like encryption and required tags) into shared modules so every team gets them automatically.
- **Collaboration:** Publish tested modules in the public Terraform Registry or a private organizational registry.

### 5a.2: The `module` Block and Module Sources

You call a child module with a `module` block:

```hcl
module "web_server" {
  source  = "./modules/web_server"
  # version = "~> 2.0" # Allowed ONLY for Registry modules, not local paths

  instance_type = "t3.micro"
  environment   = "dev"
}
```

The `source` argument is **mandatory** and tells Terraform where to fetch the module's code. **Important rule:** `source` must be a static literal string; you cannot interpolate variables into `source` because Terraform resolves modules during `terraform init`, before variables are evaluated.

| Source Type | Example `source` Value | Supports `version` Argument? | Notes |
|---|---|---|---|
| **Local path** | `"./modules/network"` or `"../shared/vpc"` | No | Must start with `./` or `../` (otherwise Terraform treats it as a Registry address!). Read directly from disk; no download needed. |
| **Public Terraform Registry** | `"hashicorp/consul/aws"` | **Yes** | Format: `<NAMESPACE>/<NAME>/<PROVIDER>`. The `registry.terraform.io/` hostname prefix is optional. |
| **Private Terraform Registry** | `"app.terraform.io/my-org/vpc/aws"` | **Yes** | Format: `<HOSTNAME>/<NAMESPACE>/<NAME>/<PROVIDER>`. Hostname is **required**. |
| **GitHub (shorthand)** | `"github.com/org/repo"` or `"github.com/org/repo?ref=v1.2.0"` | No (use `?ref=`) | Clones over HTTPS by default. Use `git@github.com:org/repo.git` for SSH. |
| **Generic Git** | `"git::https://example.com/repo.git?ref=v1.2.0"` | No (use `?ref=`) | `ref` can point to a Git tag (recommended), branch name, or commit SHA. |
| **S3 / GCS / HTTP archive** | `"s3::https://s3.amazonaws.com/bucket/mod.zip"` | No | Downloads and extracts archive files (`.zip`, `.tar.gz`, etc.). |

#### Submodules with Double-Slash (`//`)

Sometimes a single Git repository or Registry package contains several sub-modules inside a `modules/` subfolder. Use a **double slash (`//`)** to separate the package root from the internal subdirectory path:

```hcl
module "consul_cluster" {
  source  = "hashicorp/consul/aws//modules/consul-cluster"
  version = "~> 0.11"
}
```

#### How `terraform init` Installs Modules

When you run `terraform init`:
1. For **local path modules** (`./modules/...`), Terraform registers a pointer directly to that directory on disk. When you edit files inside an already-initialized local module, the next `terraform plan` picks up your edits immediately (you only need `terraform init` again if you add a brand-new `module` block or change its `source`).
2. For **remote modules** (Registry, Git, S3, HTTP), Terraform downloads and caches a copy inside `.terraform/modules/`. To pull a newer version later, update the constraint (or `?ref=`) and run `terraform init -upgrade` (or `terraform get -update`).

### 5a.3: Standard Module Structure

HashiCorp recommends a predictable file layout so both humans and the Terraform Registry know where to find everything:

```text
my-module/
├── main.tf          # Primary resource and data blocks
├── variables.tf     # Input variable declarations (with descriptions)
├── outputs.tf       # Output value declarations (with descriptions)
├── README.md        # Usage docs, inputs, outputs, required permissions
├── LICENSE          # Distribution license (important for shared/public modules)
├── modules/         # Optional nested submodules (referenced with //)
└── examples/        # Optional runnable usage examples
```

> **Exam trap:** `README.md`, `variables.tf`, and `outputs.tf` are **strongly recommended conventions**, not strict runtime requirements. Terraform will happily execute a module that contains only `main.tf` (as long as it has valid HCL). However, `README.md` is what makes the module usable by teammates and renders its homepage on the Terraform Registry.

### 5a.4: Module Design Patterns (Leaf vs Composition)

As your codebase grows, keep modules clean by picking one of two clear roles:

- **Leaf (resource) modules:** Wrap a small, cohesive set of resources (for example, an encrypted S3 bucket with logging and lifecycle rules). Keep them small and composable.
- **Composition (service) modules:** Combine multiple leaf modules into an opinionated application stack (for example, `web-service` combining networking, load balancing, and compute).
- **Avoid deep nesting:** HashiCorp advises against deeply nested module chains (A calls B calls C calls D). Pass outputs between sibling modules from the root or composition layer instead.

### 5a.5: Hands-On Lab: Sourcing a Local Module

**Runnable example:** [`examples/05a-local-module/`](./examples/05a-local-module/) (`✅ validated (fmt+validate, Terraform 1.15.8)`, `▶️ executed locally (Terraform 1.15.8)`).

Inspect [`main.tf`](./examples/05a-local-module/main.tf) and the child module files inside [`modules/greeting/`](./examples/05a-local-module/modules/greeting/main.tf) (`main.tf`, `variables.tf`, `outputs.tf`). Notice how the child module requires `recipient` (no default), makes `salutation` optional (`default = "Hello"`), uses `${path.module}` so its file path stays relative to the child module directory, and exports `file_path` via `outputs.tf`.

**Steps:**

1. Change into the lab directory, initialize, and apply:
   ```bash
   cd examples/05a-local-module
   terraform init
   terraform plan
   terraform apply -auto-approve
   ```
2. Verify the output and generated file:
   ```bash
   cat modules/greeting/greeting.txt
   ```
   You will see `Welcome, Terraform Student!`.
3. Edit `modules/greeting/main.tf` slightly (for example, add a second exclamation mark) and run `terraform plan` **without** re-running `terraform init`. Notice Terraform picks up local module changes immediately! Revert your edit and clean up:
   ```bash
   terraform destroy -auto-approve
   ```

### 5a.6: Mini-Quiz: Module Sources

#### Question O5-MQ01 (`5a` | `true-false`)
True or False: When a module is sourced from a local filesystem path such as `"./modules/network"`, you must run `terraform get` to download a cached copy before Terraform can read edits made to its `.tf` files.

#### Question O5-MQ02 (`5a` | `single`)
Which of the following is a valid `source` address for a module published in the public Terraform Registry?
- A. `"https://registry.terraform.io/hashicorp/consul/aws"`
- B. `"hashicorp/consul/aws"`
- C. `"aws/consul/hashicorp"`
- D. `"consul/aws"`

#### Question O5-MQ03 (`5a` | `multi(4)`)
Which FOUR files belong to HashiCorp's recommended standard module structure? (Select FOUR)
- A. `main.tf`
- B. `variables.tf`
- C. `terraform.tfstate`
- D. `outputs.tf`
- E. `README.md`

<details>
<summary>Show Answers (5a Mini-Quiz)</summary>

- **O5-MQ01: False**
  - **Explanation:** Local path modules are read directly from disk on every run. You do need `terraform init` when first adding a new `module` block so Terraform registers it, but there is no remote download step and edits to local module files take effect immediately on the next `plan` or `apply`.
  - **Source:** [Module Sources: Local Paths (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/sources#local-paths)

- **O5-MQ02: B (`"hashicorp/consul/aws"`)**
  - **Explanation:** Public Terraform Registry module addresses follow `<NAMESPACE>/<NAME>/<PROVIDER>`, optionally prefixed with `registry.terraform.io/` (never `https://`, which makes **A** an HTTP URL archive source instead of a Registry source!). **C** reverses the segment order, and **D** is missing the namespace segment.
  - **Source:** [Module Sources: Terraform Registry (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/sources#terraform-registry)

- **O5-MQ03: A, B, D, E**
  - **Explanation:** Standard reusable modules contain `main.tf`, `variables.tf`, `outputs.tf`, and `README.md` (along with optional `LICENSE`, `modules/`, and `examples/`). `terraform.tfstate` (**C**) is runtime state for a root deployment and must **never** be packaged inside a reusable module.
  - **Source:** [Standard Module Structure (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/structure)

</details>

---

## Objective 5b: Describe variable scope within modules

*Primary sources: [Input Variables (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/variables), [Output Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/outputs), [Providers Within Modules (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/providers)*

Imagine two neighbouring apartments in the same building. Apartment A cannot reach through the drywall to grab a coffee mug from Apartment B's kitchen. If Apartment A wants to share something with Apartment B, it hands it out the front door to the building concierge (the parent module), and the concierge delivers it to Apartment B.

That is **module encapsulation** in Terraform. Every module has its own completely isolated namespace for `resource`, `data`, `variable`, `local`, and `output` names.

### 5b.1: How Data Flows Between Modules

There are only **two legal doorways** across a module boundary:

1. **Parent -> Child (Inputs):** The child declares `variable "vpc_id" {}` blocks, and the parent passes values as arguments inside the `module` block.
2. **Child -> Parent (Outputs):** The child declares `output "subnet_ids" {}` blocks, and the parent reads them as `module.<MODULE_NAME>.<OUTPUT_NAME>`.

There is **NO direct sibling-to-sibling access**, **NO reaching from a root module directly into a child's internal resources** (like `module.network.aws_vpc.main.id` -> ERROR!), and **NO reading root module outputs from inside a child module**.

To connect two sibling modules, the parent routes the output of Module A into an input of Module B:

```hcl
module "network" {
  source = "./modules/network"
}

module "compute" {
  source = "./modules/compute"
  vpc_id = module.network.vpc_id # Parent routes output from network -> input of compute
}
```

### 5b.2: Input Requirements and Output Visibility

- **Required vs optional inputs:** Inside a child module, any `variable` with **no `default`** is required; calling the module without setting it fails validation. Variables with a `default` are optional.
- **Root vs child output display (favourite exam trap!):** After `terraform apply`, Terraform **ONLY prints outputs declared in the root module** to the CLI. Child module outputs are internal return values for the parent; if you want a child module's output printed in the terminal (or accessible via `terraform output`), the root module must explicitly re-export it in its own `output` block:
  ```hcl
  output "vpc_id" {
    value = module.network.vpc_id
  }
  ```

### 5b.3: Provider Inheritance vs Explicit `providers` Mapping

How do child modules know which AWS region or cloud account to talk to?

- **Default inheritance:** By default, a child module automatically inherits the **default (non-aliased)** provider configurations from its parent. The child module does **not** need its own `provider` block.
- **Best practice for child modules:** A child module SHOULD declare `terraform { required_providers { ... } }` to state which providers and minimum versions it requires, and SHOULD **NOT** hardcode `provider "aws" { region = ... }` blocks inside itself. Why? Because hardcoded `provider` blocks inside child modules break `count`, `for_each`, and multi-region reuse!
- **Explicit `providers` mapping:** When you need a child module to use an **aliased** provider (for example, deploying a disaster-recovery replica into `us-west-2`), the parent defines the aliased provider and passes it via the plural `providers = { ... }` meta-argument:
  ```hcl
  provider "aws" {
    region = "us-east-1"
  }

  provider "aws" {
    alias  = "west"
    region = "us-west-2"
  }

  module "app_west" {
    source = "./modules/app"
    providers = {
      aws = aws.west # Maps child's default 'aws' provider to parent's aws.west
    }
  }
  ```

### 5b.4: Hands-On Lab: Sibling Isolation & Parent Routing

**Runnable example:** [`examples/05b-module-variable-scope/`](./examples/05b-module-variable-scope/) (`✅ validated (fmt+validate, Terraform 1.15.8)`, `▶️ executed locally (Terraform 1.15.8)`).

Open [`main.tf`](./examples/05b-module-variable-scope/main.tf) to see two sibling modules (`modules/producer` using `random_pet` and `modules/consumer` using `local_file`). The root module takes `module.producer.pet_name` and passes it into `module.consumer` as `base_name`.

**Steps:**

1. Run the lab:
   ```bash
   cd examples/05b-module-variable-scope
   terraform init
   terraform apply -auto-approve
   ```
2. Check the output `generated_record_path`: notice `pet_name` itself was NOT printed in the CLI because only the child `producer` declared it, while `generated_record_path` WAS printed because the root module re-exported `module.consumer.record_path`!
3. Clean up:
   ```bash
   terraform destroy -auto-approve
   ```

### 5b.5: Mini-Quiz: Variable Scope

#### Question O5-MQ04 (`5b` | `true-false`)
True or False: A child module can directly reference a sibling module's output value without passing it through the parent module.

#### Question O5-MQ05 (`5b` | `single`)
How does a child module receive configuration values from its parent module?
- A. By directly reading the parent module's `output` blocks
- B. By declaring `input` blocks inside the child module
- C. By declaring `variable` blocks inside the child module and accepting values passed as arguments in the parent's `module` block
- D. By reading the parent's local `terraform.tfvars` file directly

#### Question O5-MQ06 (`5b` | `true-false`)
True or False: If a child module does not contain a `provider` configuration block, it cannot manage any resources.

<details>
<summary>Show Answers (5b Mini-Quiz)</summary>

- **O5-MQ04: False**
  - **Explanation:** Sibling modules are completely isolated from one another. The parent module must capture Module A's output (`module.a.some_value`) and pass it into Module B as an input argument.
  - **Source:** [Module Composition (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/composition)

- **O5-MQ05: C (Declaring `variable` blocks in the child and passing arguments in the `module` block)**
  - **Explanation:** Input variables are the official input interface of a module. Children cannot read parent outputs (**A**), Terraform has no `input` block keyword (**B**), and `.tfvars` files only populate root module variables (**D**).
  - **Source:** [Calling a Child Module (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/syntax)

- **O5-MQ06: False**
  - **Explanation:** A child module automatically inherits the parent's default (non-aliased) provider configurations. In fact, leaving configured `provider` blocks out of child modules is HashiCorp's recommended best practice.
  - **Source:** [Providers Within Modules (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/providers)

</details>

---

## Objective 5c: Use modules in configuration

*Primary sources: [Module Block Syntax (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/syntax), [Module Meta-Arguments (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/syntax#meta-arguments)*

### 5c.1: Module Meta-Arguments (`count`, `for_each`, `depends_on`, `providers`)

Since Terraform 0.13, `module` blocks support four core meta-arguments (notice what is **NOT** on this list: `lifecycle` and singular `provider` are NOT valid on `module` blocks!):

1. **`count`:** Stamps out `N` indexed copies (`module.server[0]`, `module.server[1]`) or acts as an on/off feature flag (`count = var.enabled ? 1 : 0`).
2. **`for_each`:** Stamps out named copies keyed by a map or `set(string)` (`module.documents["alpha"]`, `module.documents["beta"]`). Just like on resources, prefer `for_each` over `count` whenever module instances have distinct identities so removing one item does not shift indices and recreate the others!
3. **`depends_on`:** Forces every resource inside this module to wait until another resource or module in the **parent** finishes. Remember: parent-level `depends_on` cannot point to an internal resource hidden inside another child module; it points to objects visible in the parent (`module.database`, `aws_iam_policy.base`).
4. **`providers`:** Maps child provider names to parent provider configurations (including aliased providers).

**Reading outputs from a `for_each` module:**
When a module uses `for_each`, `module.<NAME>` becomes a map of module objects, each exposing only its declared `output` names:

```hcl
output "created_files" {
  value = { for k, m in module.documents : k => m.file_path }
}
```

> **Common beginner bug:** Trying to write `m.this.filename` (reaching straight into `resource "local_file" "this"` inside the child module) fails validation! You MUST declare `output "file_path"` inside the child module and read `m.file_path`.

### 5c.2: Hands-On Lab: Multi-Instance Module with `for_each`

**Runnable example:** [`examples/05c-module-for-each/`](./examples/05c-module-for-each/) (`✅ validated (fmt+validate, Terraform 1.15.8)`, `▶️ executed locally (Terraform 1.15.8)`).

Inspect [`main.tf`](./examples/05c-module-for-each/main.tf) and [`modules/named_file/`](./examples/05c-module-for-each/modules/named_file/main.tf) (`variables.tf`, `main.tf`, `outputs.tf`). Notice how `modules/named_file/outputs.tf` exposes `output "file_path"`, allowing the root module to collect all three paths cleanly with `{ for k, m in module.documents : k => m.file_path }`.

**Steps:**

1. Run the lab:
   ```bash
   cd examples/05c-module-for-each
   terraform init
   terraform apply -auto-approve
   ```
2. Observe the three distinct module instances in the apply log (`module.documents["alpha"]`, `module.documents["beta"]`, `module.documents["gamma"]`) and inspect the `created_files` output map.
3. Clean up:
   ```bash
   terraform destroy -auto-approve
   ```

### 5c.3: Multi-Region AWS Provider Mapping Pattern (Reference Example)

*Cloud snippet (`🧪 syntax-only` | Provider: `hashicorp/aws >= 5.0` | Auth: AWS credentials | Cost: minimal S3 storage if applied | Cleanup: `terraform destroy`)*

Notice that in modern AWS provider versions (v4+), S3 buckets no longer use the deprecated inline `acl = "private"` argument on `aws_s3_bucket` (access control is managed via separate `aws_s3_bucket_ownership_controls` / `aws_s3_bucket_public_access_block` resources).

```hcl
# Child module: modules/bucket/main.tf
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

variable "bucket_name" {
  type = string
}

resource "aws_s3_bucket" "this" {
  bucket = var.bucket_name
}

output "bucket_arn" {
  value = aws_s3_bucket.this.arn
}
```

```hcl
# Root module: main.tf
provider "aws" {
  region = "us-east-1"
}

provider "aws" {
  alias  = "west"
  region = "us-west-2"
}

module "east_bucket" {
  source      = "./modules/bucket"
  bucket_name = "my-org-east-assets-2026"
  # Inherits default 'aws' provider (us-east-1)
}

module "west_bucket" {
  source      = "./modules/bucket"
  bucket_name = "my-org-west-assets-2026"
  providers = {
    aws = aws.west # Maps child's default 'aws' to parent's aliased aws.west
  }
}
```

### 5c.4: Mini-Quiz: Using Modules in Configuration

#### Question O5-MQ07 (`5c` | `true-false`)
True or False: The `providers` meta-argument inside a `module` block maps provider names expected by the child module to specific provider configurations defined in the parent module.

#### Question O5-MQ08 (`5c` | `single`)
You need to deploy three instances of a child module, each identified by a unique environment name (`"dev"`, `"staging"`, `"prod"`). Which approach is recommended?
- A. Use `count = 3` and index into a list with `count.index`.
- B. Use `for_each = toset(["dev", "staging", "prod"])` on the `module` block and pass `each.key`.
- C. Copy and paste the same `module` block three times with identical names.
- D. Declare three separate provider aliases even though all environments live in one region and account.

#### Question O5-MQ09 (`5c` | `multi(3)`)
Which THREE meta-arguments are supported directly on a `module` block? (Select THREE)
- A. `depends_on`
- B. `lifecycle`
- C. `count`
- D. `for_each`
- E. `provider`

<details>
<summary>Show Answers (5c Mini-Quiz)</summary>

- **O5-MQ07: True**
  - **Explanation:** The `providers` map explicitly hands parent provider configurations (including aliased ones like `aws.west`) to the child module so the child never has to hardcode regions or credentials.
  - **Source:** [Providers Within Modules (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/providers)

- **O5-MQ08: B (`for_each = toset(["dev", "staging", "prod"])`)**
  - **Explanation:** `for_each` addresses each module instance by its stable string key (`module.app["dev"]`, `module.app["prod"]`), preventing index-shifting headaches if an environment is added or removed later. Using `count` (**A**) relies on fragile numeric indices, duplicate module block names (**C**) fail validation, and provider aliases (**D**) are for different accounts/regions, not naming instances.
  - **Source:** [Module Meta-Arguments (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/syntax#meta-arguments)

- **O5-MQ09: A, C, D (`depends_on`, `count`, `for_each`)**
  - **Explanation:** Valid `module` meta-arguments are `source`, `version` (registry only), `count`, `for_each`, `depends_on`, and `providers` (plural!). `lifecycle` (**B**) only works on `resource`/`data` blocks, and singular `provider` (**E**) is for resources, not modules.
  - **Source:** [Module Meta-Arguments (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/syntax#meta-arguments)

</details>

---

## Objective 5d: Manage module versions

*Primary sources: [Module Block `version` Argument (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/syntax#version), [Dependency Lock File (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/files/dependency-lock)*

Imagine your team uses a community VPC module from the Terraform Registry and forgets to write a `version` line. You run `terraform init` in January and get `v5.1.0`. Your teammate clones the repo in April after the module author publishes breaking release `v6.0.0`, runs `terraform init`, and suddenly their `terraform plan` wants to tear down and rebuild production subnets.

Always pin module versions!

### 5d.1: Pinning Registry Modules vs Git Modules

- **Registry modules (public or private):** Use the `version` argument with standard version constraint operators (`=`, `!=`, `>=`, `<=`, `~>`):
  ```hcl
  module "vpc" {
    source  = "terraform-aws-modules/vpc/aws"
    version = "~> 5.0" # Allows 5.x updates, blocks breaking 6.0.0
  }
  ```
  If you omit `version`, Terraform downloads the **latest** available version when the module is first installed.
- **Git modules:** The `version` argument is **NOT allowed** on Git sources. Instead, append the `?ref=` query parameter to pin a Git tag (recommended), commit SHA, or branch:
  ```hcl
  module "internal_vpc" {
    source = "git::https://github.com/my-org/terraform-vpc.git?ref=v1.4.2"
  }
  ```
  Avoid pointing production code to a moving branch like `?ref=main`; pin an immutable tag or commit SHA.
- **Upgrading remote modules:** Editing `version` (or `?ref=`) alone does not update the cached files in `.terraform/modules/`. Run `terraform init -upgrade` (or `terraform get -update`) so Terraform fetches the newly matched release, then review `terraform plan` carefully in staging before applying to production.

### 5d.2: Provider Versioning vs Module Versioning

This comparison table is one of the sharpest exam differentiators in Objective 5. Pay special attention to the `.terraform.lock.hcl` row!

| Dimension | Provider Versioning | Module Versioning |
|---|---|---|
| **Where constraints are declared** | `terraform { required_providers { ... } }` | `module "<name>" { version = "..." }` (Registry) or `?ref=` (Git) |
| **Recorded in `.terraform.lock.hcl`?** | **YES** (exact version + cryptographic hashes) | **NO!** `.terraform.lock.hcl` tracks providers ONLY, never modules |
| **How team consistency is enforced** | Commit `.terraform.lock.hcl` to Git | Pin tight `version` constraints (or exact version / Git tag or SHA) in `.tf` code |
| **Where cached locally** | `.terraform/providers/` | `.terraform/modules/` (remote modules only; local modules read from disk) |
| **How to upgrade** | `terraform init -upgrade` | `terraform init -upgrade` (or `terraform get -update`) |
| **Supports `version` argument on all sources?** | Yes (Registry providers) | **No:** Registry modules ONLY (local paths have no version; Git uses `?ref=`) |

### 5d.3: Mini-Quiz: Managing Module Versions

#### Question O5-MQ10 (`5d` | `true-false`)
True or False: Terraform automatically records resolved module versions inside `.terraform.lock.hcl` to guarantee identical module versions across team members.

#### Question O5-MQ11 (`5d` | `single`)
You want to upgrade a Terraform Registry module from `~> 1.0` to `~> 2.0`. What is the correct workflow?
- A. Update the `version` argument and run `terraform apply` immediately.
- B. Update the `version` argument and run `terraform init -upgrade` before planning and applying.
- C. Edit `.terraform.lock.hcl` manually to bump the module version.
- D. Run `terraform validate -upgrade`.

#### Question O5-MQ12 (`5d` | `multi(2)`)
Which TWO module `source` formats support the `version` argument inside a `module` block? (Select TWO)
- A. Local path (`"./modules/network"`)
- B. Public Terraform Registry (`"hashicorp/consul/aws"`)
- C. Generic Git URL (`"git::https://example.com/repo.git"`)
- D. Private Terraform Registry (`"app.terraform.io/my-org/vpc/aws"`)

<details>
<summary>Show Answers (5d Mini-Quiz)</summary>

- **O5-MQ10: False**
  - **Explanation:** `.terraform.lock.hcl` ONLY locks **providers**, never modules! That is why pinning module versions explicitly in your `module` block (`version = "5.1.0"` or `?ref=v1.2.0`) is critical for team reproducibility.
  - **Source:** [Dependency Lock File (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/files/dependency-lock)

- **O5-MQ11: B (Update `version` and run `terraform init -upgrade`)**
  - **Explanation:** Remote modules are cached in `.terraform/modules/`. Changing the `version` constraint in `.tf` code requires running `terraform init -upgrade` so Terraform downloads the new release before `plan`/`apply`. `apply` alone (**A**) will fail or use stale cached files, `.terraform.lock.hcl` (**C**) does not track modules, and `validate -upgrade` (**D**) does not exist.
  - **Source:** [Command: init (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/init#upgrade)

- **O5-MQ12: B, D**
  - **Explanation:** Only Registry modules support the `version` argument: both the public Terraform Registry (**B**, 3 segments) and private Terraform Registries (**D**, 4 segments starting with the registry hostname like `app.terraform.io/`). Local paths (**A**) are read directly from disk, and Git sources (**C**) use `?ref=` in the URL instead of `version`.
  - **Source:** [Module Block `version` Argument (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/syntax#version)

</details>

---

## How HashiCorp Can Test This

Watch for these seven recurring exam angles on Objective 5:

1. **Modules are NOT in `.terraform.lock.hcl`:** If a question claims `.terraform.lock.hcl` pins module versions, it is **False**. Only providers live in the lock file.
2. **Public vs Private Registry source formats:** Public = `NAMESPACE/NAME/PROVIDER` (optional `registry.terraform.io/` prefix). Private = `HOSTNAME/NAMESPACE/NAME/PROVIDER` (hostname **required**). Local = MUST start with `./` or `../`.
3. **`version` vs `?ref=`:** `version` ONLY works for Registry modules. Git sources use `?ref=<tag|branch|sha>`.
4. **Child outputs are silent unless re-exported:** After `terraform apply`, only **root module** outputs print in the terminal.
5. **Strict encapsulation:** Siblings cannot talk directly, roots cannot grab `module.x.aws_vpc.main.id` (must use `output`), and children cannot read root outputs.
6. **`providers` (plural) vs `provider` (singular) and no `lifecycle`:** On a `module` block, you use `providers = { aws = aws.west }`, `count`, `for_each`, and `depends_on`. `lifecycle` and singular `provider` are resource meta-arguments, not module meta-arguments.
7. **Double-slash (`//`) submodule syntax:** `source = "hashicorp/consul/aws//modules/consul-cluster"` points to a subdirectory inside the module package.

---

## Objective 5 Quiz: Terraform Modules

*These are original certification-style practice questions aligned to Terraform 1.12. Record your answers for all 25 questions (`O5-Q01` to `O5-Q25`) before opening the answer key.*

#### Question O5-Q01 (`5b` | `true-false`)
True or False: A child module's `output` block can directly reference an input variable defined inside a sibling module.

#### Question O5-Q02 (`5a` | `single`)
Which `source` value correctly references a local child module located in the `./modules/network` directory relative to the root module?
- A. `"./network"`
- B. `"./modules/network"`
- C. `"modules/network"`
- D. `"local/network"`

#### Question O5-Q03 (`5d` | `multi(2)`)
Which TWO module `source` strings use valid Terraform syntax to pin a specific Git revision? (Select TWO)
- A. `"git::https://example.com/vpc.git?ref=v1.2.0"`
- B. `"github.com/org/vpc?ref=51d46297"`
- C. `"github.com/org/vpc?branch=main"`
- D. `"git::https://example.com/vpc.git?version=1.2.0"`

#### Question O5-Q04 (`5b` | `true-false`)
True or False: The `providers` argument in a `module` block lets a child module hide its own hardcoded provider credentials so the parent module cannot override them.

#### Question O5-Q05 (`5b` | `single`)
How does a root module reference an output named `vpc_id` exposed by a child module named `network`?
- A. `data.module.network.vpc_id`
- B. `module.network.output.vpc_id`
- C. `module.network.vpc_id`
- D. `network.vpc_id`

#### Question O5-Q06 (`5b` | `single`)
What is the default behaviour for provider configurations in a child module when the parent does not pass a `providers` map?
- A. Child modules must always declare their own configured `provider` blocks.
- B. Child modules inherit only aliased providers from the parent.
- C. Child modules inherit the default (non-aliased) provider configurations from the parent.
- D. Child modules cannot provision resources until `providers` is explicitly set.

#### Question O5-Q07 (`5a` | `true-false`)
True or False: After editing a resource inside an already-initialized local child module (`source = "./modules/app"`), you must run `terraform init -upgrade` before `terraform plan` will detect your changes.

#### Question O5-Q08 (`5c` | `multi(3)`)
Which THREE of the following are valid arguments inside a `module` block? (Select THREE)
- A. `source`
- B. `version`
- C. `backend`
- D. `depends_on`
- E. `lifecycle`

#### Question O5-Q09 (`5b` | `true-false`)
True or False: A child module can directly read the root module's `output` values using `root.OUTPUT_NAME`.

#### Question O5-Q10 (`5c` | `single`)
You have a reusable VPC module and want to deploy three separate VPCs keyed by environment name (`"dev"`, `"staging"`, `"prod"`). Which approach is recommended?
- A. Hardcode `count = 3` inside the child module's `aws_vpc` resource.
- B. Use `for_each` on the `module` block with the set or map of environment names.
- C. Put all three environments inside one `locals` block without using `module`.
- D. Create a separate provider alias for every environment even when they share one region and account.

#### Question O5-Q11 (`5d` | `single`)
What happens if you omit the `version` argument on a `module` block that sources a module from the public Terraform Registry?
- A. Terraform raises a validation error because `version` is mandatory.
- B. Terraform downloads the latest version available when the module is first installed.
- C. Terraform reads the module version from `.terraform.lock.hcl`.
- D. Terraform prompts interactively for a version number.

#### Question O5-Q12 (`5a` | `true-false`)
True or False: A child module must contain a `README.md` file in order for Terraform to initialize and execute it.

#### Question O5-Q13 (`5b` | `multi(2)`)
Which TWO statements accurately describe variable and output scope in Terraform modules? (Select TWO)
- A. Input variables declared inside a child module can be read directly by the root module using `module.NAME.var.X`.
- B. A child module's outputs can be read by its parent using `module.NAME.OUTPUT_NAME`.
- C. Sibling modules can reference each other's locals without routing through the parent.
- D. A parent module supplies values to a child module's input variables through arguments in the `module` block.

#### Question O5-Q14 (`5c` | `true-false`)
True or False: When `for_each` is used on a `module` block, Terraform creates all resources inside every module instance in parallel, ignoring internal dependencies between resources inside the module.

#### Question O5-Q15 (`5a` | `single`)
In HashiCorp's standard module structure, which file conventionally declares the module's input variables?
- A. `main.tf`
- B. `outputs.tf`
- C. `variables.tf`
- D. `README.md`

#### Question O5-Q16 (`5d` | `multi(2)`)
Which TWO actions are typically required to upgrade a pinned Terraform Registry module from version `1.x` to `2.x`? (Select TWO)
- A. Run `terraform apply -upgrade`
- B. Update the `version` constraint inside the `module` block
- C. Run `terraform init -upgrade`
- D. Delete the child module's `outputs.tf` file

#### Question O5-Q17 (`5b` | `true-false`)
True or False: A child module can include a `terraform { required_providers { ... } }` block to declare the providers and minimum versions it requires.

#### Question O5-Q18 (`5a` | `single`)
What does the double slash (`//`) signify in `source = "hashicorp/consul/aws//modules/consul-cluster"`?
- A. It starts an inline HCL comment.
- B. It separates the Registry module package address from a subdirectory path inside the repository.
- C. It indicates that the module requires two provider configurations.
- D. It specifies a version constraint range.

#### Question O5-Q19 (`5c` | `true-false`)
True or False: The `depends_on` meta-argument on a `module` block in the root module can reference an individual resource address inside another child module directly (for example, `depends_on = [module.db.aws_db_instance.primary]`).

#### Question O5-Q20 (`5b` | `single`)
Module A exports an output named `subnet_ids`, and sibling Module B needs those subnet IDs to launch compute instances. How should you pass the value?
- A. Reference `module.A.subnet_ids` directly inside Module B's `main.tf`.
- B. Pass `subnet_ids = module.A.subnet_ids` as an argument in Module B's `module` block inside the root module.
- C. Use a `terraform_remote_state` data source inside Module B pointing to Module A.
- D. Declare a `global` variable shared by both child modules.

#### Question O5-Q21 (`5d` | `compare`)
Why can two engineers running `terraform init` on the same Git commit receive different versions of an unpinned Terraform Registry module even though `.terraform.lock.hcl` is committed to version control?
- A. `.terraform.lock.hcl` only works with HCP Terraform, not local CLI runs.
- B. `.terraform.lock.hcl` records provider versions and checksums only; it does not lock module versions.
- C. `.terraform.lock.hcl` ignores modules sourced from `registry.terraform.io` unless `-lockfile=readonly` is passed.
- D. Terraform always ignores `.terraform.lock.hcl` when `module` blocks are present.

#### Question O5-Q22 (`5a` | `code`)
Which `source` address format is valid for a module hosted in a **private** Terraform Registry on HCP Terraform?
- A. `"my-org/vpc/aws"`
- B. `"app.terraform.io/my-org/vpc/aws"`
- C. `"private::my-org/vpc/aws"`
- D. `"./app.terraform.io/my-org/vpc/aws"`

#### Question O5-Q23 (`5b` | `scenario`)
You add `output "bucket_name" { value = aws_s3_bucket.this.id }` inside a child module `modules/storage` and run `terraform apply` from the root module, but `bucket_name` does not appear in the CLI `Outputs:` summary. Why?
- A. Child module outputs are only printed when `sensitive = false` is explicitly set.
- B. Terraform only displays outputs declared in the root module; the root module must declare its own `output` block referencing `module.storage.bucket_name`.
- C. You must run `terraform output -recursive` to view child module outputs.
- D. `aws_s3_bucket.this.id` is not exported until the second `terraform apply`.

#### Question O5-Q24 (`5c` | `troubleshoot`)
A root module calls `module "documents" { source = "./modules/named_file"; for_each = toset(["alpha", "beta"]) }`. The root module tries to read `module.documents["alpha"].this.filename` where `local_file.this` is a resource inside the child module, and `terraform validate` fails. How do you fix this?
- A. Change the expression to `module.documents["alpha"].local_file.this.filename`.
- B. Declare an `output "file_path"` inside the child module exporting `local_file.this.filename`, then reference `module.documents["alpha"].file_path` in the root module.
- C. Add `export = true` to `resource "local_file" "this"` inside the child module.
- D. Move the `for_each` block inside the child module.

#### Question O5-Q25 (`5c` | `scenario`)
Your root module defines a default `provider "aws"` for `us-east-1` and an aliased `provider "aws"` (`alias = "west"`) for `us-west-2`. You want a child module `module "dr_stack"` to create its resources in `us-west-2` while keeping the child module reusable. What should you do?
- A. Add `provider "aws" { region = "us-west-2" }` inside the child module's `main.tf`.
- B. Pass `providers = { aws = aws.west }` inside the `module "dr_stack"` block in the root module.
- C. Pass `provider = aws.west` inside the `module "dr_stack"` block in the root module.
- D. Set `region = "us-west-2"` in `terraform.tfvars` and Terraform will automatically pick `aws.west`.

<details>
<summary>Show Answers and Explanations (Objective 5 Quiz)</summary>

- **O5-Q01: False**
  - **Explanation:** Modules are isolated namespaces. A child module cannot reach into a sibling module's variables or outputs directly; data always flows out to the parent via `output` and back into the sibling via input arguments.
  - **Source:** [Module Composition (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/composition)

- **O5-Q02: B (`"./modules/network"`)**
  - **Explanation:** Local module paths MUST begin with `./` or `../`. Without `./`, `"modules/network"` (**C**) is parsed as a Registry address (and fails). `"./network"` (**A**) points to the wrong folder, and `"local/network"` (**D**) is not a valid local path format.
  - **Source:** [Module Sources: Local Paths (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/sources#local-paths)

- **O5-Q03: A, B**
  - **Explanation:** Git module sources pin revisions exclusively through the `?ref=` query parameter, which accepts a Git tag (**A**, `v1.2.0`), commit SHA (**B**, `51d46297`), or branch name. Terraform does NOT support `?branch=` (**C**) or `?version=` (**D**) query parameters on Git URLs.
  - **Source:** [Module Sources: Generic Git Repository (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/sources#generic-git-repository)

- **O5-Q04: False**
  - **Explanation:** It is the exact opposite: the parent uses `providers` to hand specific provider configurations down to the child module. Child modules should not hardcode credentials or configured `provider` blocks.
  - **Source:** [Providers Within Modules (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/providers)

- **O5-Q05: C (`module.network.vpc_id`)**
  - **Explanation:** Parent modules always read child outputs with `module.<MODULE_NAME>.<OUTPUT_NAME>`. There is no `data.module.` prefix (**A**), no `.output.` keyword (**B**), and you cannot omit `module.` (**D**).
  - **Source:** [Output Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/outputs)

- **O5-Q06: C (Inherit default non-aliased provider configurations from parent)**
  - **Explanation:** Every child module automatically inherits the parent's default (non-aliased) providers. Aliased providers are never inherited automatically (**B**); they must be mapped via `providers = { ... }`.
  - **Source:** [Providers Within Modules (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/providers)

- **O5-Q07: False**
  - **Explanation:** Local modules are read directly from your filesystem on every run, not copied from a remote registry. Once initialized, edits inside `./modules/app` show up immediately on the next `terraform plan` without needing `init -upgrade`.
  - **Source:** [Module Sources: Local Paths (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/sources#local-paths)

- **O5-Q08: A, B, D (`source`, `version`, `depends_on`)**
  - **Explanation:** `source` (required), `version` (registry modules only), and `depends_on` are all valid inside a `module` block. `backend` (**C**) lives inside `terraform {}`, and `lifecycle` (**E**) belongs inside `resource`/`data` blocks.
  - **Source:** [Module Block Syntax (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/syntax)

- **O5-Q09: False**
  - **Explanation:** Data flows down into child modules through input variables, never by reaching up into root outputs (there is no `root.` reference syntax).
  - **Source:** [Output Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/outputs)

- **O5-Q10: B (Use `for_each` on the `module` block)**
  - **Explanation:** Putting `for_each` on the `module` block gives you three cleanly isolated module instances keyed by environment name (`module.vpc["dev"]`, `module.vpc["prod"]`). Hardcoding `count = 3` inside the module (**A**) destroys reusability, `locals` (**C**) cannot create resources, and unnecessary aliases (**D**) solve the wrong problem.
  - **Source:** [Module Meta-Arguments (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/syntax#meta-arguments)

- **O5-Q11: B (Downloads the latest available version when first installed)**
  - **Explanation:** `version` is technically optional, so omitting it tells Terraform to grab whatever the newest published version happens to be during `init`. Always pin `version` so teammates do not silently pull a breaking major update later.
  - **Source:** [Module Block `version` Argument (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/syntax#version)

- **O5-Q12: False**
  - **Explanation:** `README.md` is a strong best practice for human teammates and the Terraform Registry, but Terraform CLI does not require it to initialize or apply a module.
  - **Source:** [Standard Module Structure (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/structure)

- **O5-Q13: B, D**
  - **Explanation:** Parents read child outputs via `module.NAME.OUTPUT_NAME` (**B**) and send inputs into children via arguments in the `module` block (**D**). Child variables are private (**A**) and sibling modules cannot read each other's locals (**C**).
  - **Source:** [Modules Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules)

- **O5-Q14: False**
  - **Explanation:** Terraform builds one unified dependency graph across every module instance. Even though multiple module instances can run in parallel, every implicit and explicit dependency inside each module instance is still strictly respected.
  - **Source:** [Resource Graph (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/graph)

- **O5-Q15: C (`variables.tf`)**
  - **Explanation:** By convention, input variables live in `variables.tf`, outputs live in `outputs.tf` (**B**), main resources live in `main.tf` (**A**), and documentation lives in `README.md` (**D**).
  - **Source:** [Standard Module Structure (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/structure)

- **O5-Q16: B, C**
  - **Explanation:** First widen/update the `version` constraint in the `module` block (**B**), then run `terraform init -upgrade` (**C**) so Terraform downloads the newer release into `.terraform/modules/`. `terraform apply -upgrade` (**A**) does not exist, and deleting `outputs.tf` (**D**) breaks the module.
  - **Source:** [Command: init (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/init#upgrade)

- **O5-Q17: True**
  - **Explanation:** Declaring `required_providers` inside a child module is recommended best practice so Terraform knows which provider plugins and minimum versions the module needs, while leaving the actual `provider` configuration block to the root module.
  - **Source:** [Providers Within Modules (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/providers)

- **O5-Q18: B (Separates the package address from a subdirectory path)**
  - **Explanation:** The `//` delimiter tells Terraform to download the `hashicorp/consul/aws` module repository and then load the submodule located inside `modules/consul-cluster`.
  - **Source:** [Modules in Package Sub-directories (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/sources#modules-in-package-sub-directories)

- **O5-Q19: False**
  - **Explanation:** A parent module's `depends_on` can only reference objects in its own scope (such as `module.db` as a whole or a root-level resource), never internal resources encapsulated inside a child module.
  - **Source:** [The `depends_on` Meta-Argument (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/depends_on)

- **O5-Q20: B (Pass `subnet_ids = module.A.subnet_ids` in the root module)**
  - **Explanation:** Because siblings are isolated, the root module acts as the router: it reads `module.A.subnet_ids` and hands it to Module B as an input argument. Direct sibling access (**A**) fails, `terraform_remote_state` (**C**) is for separate state files/workspaces, and Terraform has no `global` variable keyword (**D**).
  - **Source:** [Module Composition (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/composition)

- **O5-Q21: B (`.terraform.lock.hcl` tracks providers only, never modules)**
  - **Explanation:** This is one of the most tested differences between providers and modules. The dependency lock file only locks provider plugins; module consistency depends entirely on pinning `version` (or `?ref=`) directly in your `.tf` files.
  - **Source:** [Dependency Lock File (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/files/dependency-lock)

- **O5-Q22: B (`"app.terraform.io/my-org/vpc/aws"`)**
  - **Explanation:** Private Registry module sources MUST include the registry hostname (`<HOSTNAME>/<NAMESPACE>/<NAME>/<PROVIDER>`). Without a hostname (**A**), Terraform looks in the public Registry; `private::` (**C**) is invalid syntax, and `./` (**D**) tells Terraform to look on your local disk.
  - **Source:** [Module Sources: Terraform Registry (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/sources#terraform-registry)

- **O5-Q23: B (Terraform only displays root module outputs in the CLI)**
  - **Explanation:** Child module outputs exist to return data to the parent module. To display a value in the CLI after `apply`, declare a matching `output` block in the root module referencing `module.storage.bucket_name`.
  - **Source:** [Output Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/outputs)

- **O5-Q24: B (Declare `output "file_path"` in the child and reference `module.documents["alpha"].file_path`)**
  - **Explanation:** Root modules cannot reach inside a child module's private resources (`local_file.this`). Adding an `output` block in the child module exposes the attribute cleanly through the module interface. **A** still tries to access an internal resource, `export = true` (**C**) does not exist, and moving `for_each` (**D**) does not expose internal resources.
  - **Source:** [Output Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/outputs)

- **O5-Q25: B (Pass `providers = { aws = aws.west }` inside `module "dr_stack"`)**
  - **Explanation:** The plural `providers` map connects the child module's `aws` provider name to the parent's `aws.west` alias without breaking module reusability. Hardcoding `provider "aws"` inside the child (**A**) ruins reusability and breaks `count`/`for_each`, singular `provider` (**C**) is invalid on `module` blocks, and `terraform.tfvars` (**D**) does not auto-select aliases.
  - **Source:** [Providers Within Modules (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/providers)

</details>

---

## Quick Revision Summary

- **Sources (`5a`):** Local paths need `./` or `../` (read directly from disk). Public Registry uses `NAMESPACE/NAME/PROVIDER`; Private Registry requires `HOSTNAME/NAMESPACE/NAME/PROVIDER`. Use `//` for package subdirectories.
- **Scope (`5b`):** Every module is an isolated namespace. Data flows Parent -> Child via `variable`, and Child -> Parent via `output` (`module.NAME.OUTPUT`). Siblings communicate through the parent. Only root module outputs print in CLI after `apply`.
- **Usage (`5c`):** `module` blocks support `source`, `version` (registry only), `count`, `for_each`, `depends_on`, and `providers` (plural). Never put configured `provider` blocks inside reusable child modules; declare `required_providers` in the child and pass aliases from the root via `providers = { ... }`.
- **Versions (`5d`):** Pin Registry modules with `version = "~> X.Y"` and Git modules with `?ref=vX.Y.Z`. Upgrade with `terraform init -upgrade`. **Module versions are NOT recorded in `.terraform.lock.hcl`** (only providers are).

---

## Official References

- [Modules Overview (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules)
- [Module Block Syntax (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/syntax)
- [Module Sources (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/sources)
- [Standard Module Structure (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/structure)
- [Providers Within Modules (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/providers)
- [Module Composition (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/composition)
- [Dependency Lock File (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/files/dependency-lock)

---

> **Checkpoint before you move on:** Why did the Terraform module go to therapy? It had too many unresolved dependencies and refused to open up without an `output` block! 

>You now have the full modular mindset: source cleanly, keep namespaces isolated, pass providers from the root, and never trust an unpinned module version.
>
> **Scored under 70% on this Objective 5 quiz?** Take a quick five-minute breather, shake off the `module.X.Y` syntax, and run the three small local labs (`05a`, `05b`, `05c`) once more. On my first pass, provider inheritance vs the `providers` map and remembering that `.terraform.lock.hcl` ignores modules tripped me up too, and watching one `for_each` module actually create three files made the whole mental model click.

Next up: [Objective 6: Terraform State Management](./06-Terraform-state-management.md)
