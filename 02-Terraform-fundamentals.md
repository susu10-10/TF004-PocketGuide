[← README](./README.md) | [← Previous: Objective 1](./01-Infrastructure-as-Code-with-Terraform.md) | [Next: Objective 3: Core Terraform workflow →](./03-Core-Terraform-workflow.md)

# Objective 2: Terraform fundamentals

In Objective 1, you saw Terraform create a local file on your laptop. Now let us pop the hood and see how Terraform actually pulls that off. This chapter covers two ideas that everything else in Terraform rests on: **providers** (the plugins that talk to clouds and services) and **state** (Terraform's memory of what it built).

If terms like API, plugin, or JSON state sound intimidating right now, relax. Every concept starts in plain English with a real-life scenario before we touch the HCL.

## Learning Objectives

- [**Objective 2a:** Install and version Terraform providers](#objective-2a-install-and-version-terraform-providers)
- [**Objective 2b:** Describe how Terraform uses providers](#objective-2b-describe-how-terraform-uses-providers)
- [**Objective 2c:** Write Terraform configuration using multiple providers](#objective-2c-write-terraform-configuration-using-multiple-providers)
- [**Objective 2d:** Explain how Terraform uses and manages state](#objective-2d-explain-how-terraform-uses-and-manages-state)
- [**How HashiCorp Can Test This**](#how-hashicorp-can-test-this)
- [**Objective 2 Quiz (25 Questions)**](#objective-2-quiz)
- [**Quick Revision Summary**](#quick-revision-summary)
- [**Official References**](#official-references)

---

## Objective 2a: Install and version Terraform providers

*Sources: [Providers (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/providers), [Provider Requirements (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/providers/requirements), [Dependency Lock File (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/files/dependency-lock)*

### 2a.1: What Is a Provider? (Terraform's Translators)

Here is a fun secret about Terraform: on its own, Terraform has no idea how to create an AWS virtual server, an Azure storage bucket, or even a plain text file on your computer.

Instead, Terraform relies on downloadable plugins called **providers**. Think of Terraform Core as an orchestra conductor holding the sheet music (your `.tf` files), and each provider as a specialist musician who actually knows how to play one instrument (AWS, Azure, Google Cloud, Cloudflare, or your local filesystem).

When you write:

```hcl
resource "aws_instance" "web" {
  ami           = "ami-0123456789abcdef0"
  instance_type = "t3.micro"
}
```

Terraform Core sees `"aws_instance"` and thinks: *"I do not speak AWS. Let me check my phonebook to see which plugin handles `aws`."* That phonebook is the **Terraform Registry**, and the plugin it downloads is the **AWS provider**.

Under the hood, each provider:

- Is a **separate executable program**, released and versioned independently from the `terraform` CLI binary. You can upgrade the AWS provider without upgrading Terraform itself.
- Teaches Terraform how to **Create, Read, Update, and Delete (CRUD)** resources for that platform, plus how to run read-only lookups (**data sources**).
- Has a unique **source address** written as `[hostname/]namespace/type`:
  - `hashicorp/aws` is shorthand for `registry.terraform.io/hashicorp/aws`.
  - Partner and community providers use their own namespace, such as `cloudflare/cloudflare` or `my-org/custom`.

### 2a.2: Declaring Providers and Version Constraints

Suppose you build a working AWS configuration on Friday using version `5.80.0` of the AWS provider. Six months later, AWS releases version `6.0.0` with breaking changes. If you never told Terraform which versions are safe, a fresh install could pull `6.0.0` and break your deployment right before a release.

To prevent surprises, declare every provider and its allowed version range inside the `terraform` block:

```hcl
terraform {
  required_version = ">= 1.12.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "= 3.6.3"
    }
  }
}
```

Let us read each piece in plain English:

- **Local name** (`aws`, `random`): The nickname you use inside this folder to refer to that provider.
- **Source address** (`hashicorp/aws`): Where `terraform init` downloads the plugin from.
- **Version constraint** (`"~> 5.0"`): The rule describing which plugin versions Terraform is allowed to install.

Version numbers look like `MAJOR.MINOR.PATCH` (for example `5.0.1`). Here is how the constraint operators work:

| Operator | Example | Plain-English Meaning |
|---|---|---|
| `=` (or no symbol) | `"= 3.6.3"` or `"3.6.3"` | Exact version `3.6.3` only. No surprises, no automatic bug fixes. |
| `!=` | `"!= 3.6.1"` | Anything except `3.6.1` (handy to dodge one buggy release). |
| `>=`, `>`, `<=`, `<` | `">= 5.0.0, < 6.0.0"` | Explicit range. A comma means **AND**. |
| `~>` (2 segments) | `"~> 5.0"` | **Pessimistic constraint:** lets the *last* digit grow (`5.0`, `5.1`, `5.99`), but blocks `6.0`. |
| `~>` (3 segments) | `"~> 5.0.1"` | Lets only the patch digit grow (`5.0.2`, `5.0.9`), and blocks `5.1.0`. |

> **Easy way to remember `~>`:** Count how many numbers you wrote. Only the rightmost number is allowed to climb.

### 2a.3: `terraform init` and the Dependency Lock File (`.terraform.lock.hcl`)

**Scenario:** You set `version = "~> 5.0"` and run `terraform init` on Monday. Terraform installs `5.80.0`. On Thursday, the AWS team publishes `5.81.0`. On Friday, your teammate clones your Git repository and runs `terraform init`. Without a lock file, you are running `5.80.0` while your teammate is running `5.81.0`, and your CI server might pull `5.82.0` next week.

That is why Terraform creates **`.terraform.lock.hcl`** (the dependency lock file). It records the exact version chosen and cryptographic fingerprints (**hashes**) verifying that nobody tampered with the plugin download.

When you run `terraform init`:

1. Terraform reads your `required_providers` block.
2. If `.terraform.lock.hcl` already exists and its pinned version still satisfies your constraint, Terraform installs **that exact version** instead of jumping to a newer one.
3. If no lock file exists yet (or if you pass `-upgrade`), Terraform checks the Registry for the newest matching version, downloads the plugin into `.terraform/providers/`, and writes or updates `.terraform.lock.hcl`.

**Three exam rules to burn into memory:**

- **Commit `.terraform.lock.hcl` to Git** so your whole team and CI pipeline use identical plugins. **Ignore `.terraform/`** because it holds large OS-specific binaries.
- **Never edit `.terraform.lock.hcl` by hand.** If you widen or change a version constraint in `required_providers`, a plain `terraform init` will stop and complain that the locked version no longer fits. Run `terraform init -upgrade` to pick a new matching version and refresh the lock file cleanly.
- **Cross-platform teams:** If you code on macOS (`darwin_arm64`) while CI runs on Linux (`linux_amd64`), run `terraform providers lock -platform=linux_amd64 -platform=darwin_arm64` so the lock file stores hashes for both operating systems.

### 2a.4: Hands-On Lab: Watching the Lock File Say "No"

- **Directory:** [examples/02-provider-versioning/](./examples/02-provider-versioning/main.tf)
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

resource "random_pet" "demo" {}

output "pet_name" {
  value = random_pet.demo.id
}
```

**Try it yourself:**

1. Run `cd examples/02-provider-versioning && terraform init`. Open `.terraform.lock.hcl` and spot the exact `3.6.x` version and hashes Terraform wrote.
2. Temporarily change `version` to `"~> 3.5.0"` and run `terraform init`. Watch Terraform refuse because the lock file is pinned to `3.6.x`!
3. Run `terraform init -upgrade`. Now Terraform happily installs `3.5.x` and updates `.terraform.lock.hcl`.
4. Change `version` back to `"~> 3.6.0"`, run `terraform init -upgrade`, then `terraform apply` and `terraform destroy`.

**Common mistakes to avoid:**

- Putting `.terraform.lock.hcl` into `.gitignore` by mistake. Ignore `.terraform/`; commit `.terraform.lock.hcl`.
- Assuming `~> 3.5.0` permits `3.6.0`. Three segments pin you inside `3.5.x`.

### 2a.5: Mini-Quiz: Provider Installation and Versioning

*Original certification-style practice questions.*

**O2-MQ01** `[true-false]`
Reusable child modules should hardcode `provider "aws"` blocks with region and credentials inside the module so callers cannot change them.
- A. True
- B. False

**O2-MQ02** `[single | code]`
Which versions does the provider constraint `"~> 1.2.3"` allow?
- A. Any version greater than `1.2.3`, including `2.0.0`.
- B. Any version in the `1.2.x` series (`>= 1.2.3` and `< 1.3.0`).
- C. Any version in the `1.x` series (`>= 1.2.3` and `< 2.0.0`).
- D. Exact version `1.2.3` only.

**O2-MQ03** `[multi(2)]`
Which two statements about `.terraform.lock.hcl` are true? (**Select TWO**)
- A. It should be added to `.gitignore` because it contains local binary files.
- B. It records the exact selected provider versions and verification checksums.
- C. You should hand-edit its hashes whenever upgrading providers.
- D. Running `terraform init -upgrade` updates it to newer versions allowed by your constraints.

<details>
<summary>Show answers</summary>

- **O2-MQ01: B (False)**
  - **Why it's correct:** Reusable child modules should only declare which providers they need (`required_providers`). The root module configures the region and credentials and passes aliased providers down via `providers = { ... }`.
  - **Why A is wrong:** Hardcoding a region inside a child module prevents teammates from reusing the same module in other regions or AWS accounts.
- **O2-MQ02: B**
  - **Why it's correct:** With `~>`, only the rightmost number is allowed to increase. Since `1.2.3` has three numbers, only the last digit (patch) can grow (`1.2.4`, `1.2.9`), stopping before `1.3.0`.
  - **Why the others are wrong:** **A.** Allowing `2.0.0` would require `> 1.2.3`. **C.** Allowing `1.3.0` would require `~> 1.2` (only two numbers). **D.** Pinning only `1.2.3` would use `= 1.2.3`.
- **O2-MQ03: B, D**
  - **Why it's correct:** `.terraform.lock.hcl` records exact provider versions and checksum hashes (B), and `terraform init -upgrade` safely updates it when you want newer matching versions (D).
  - **Why the others are wrong:** **A.** You should commit `.terraform.lock.hcl` to Git (ignore `.terraform/` instead). **C.** Never hand-edit hashes in the lock file.

</details>

---

## Objective 2b: Describe how Terraform uses providers

*Sources: [How Terraform Works with Plugins](https://developer.hashicorp.com/terraform/plugin/how-terraform-works), [Provider Block Reference (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/block/provider)*

### 2b.1: Core vs. Plugins (Why They Run in Separate Processes)

Think of **Terraform Core** as a construction site manager holding the blueprint and schedule, and each **provider plugin** as a licensed subcontractor working in its own room. They talk to each other over a local intercom (**RPC / gRPC**, Remote Procedure Calls).

Why does this design matter?

- **Crash isolation:** If the AWS plugin trips over a bug and crashes, Terraform Core does not implode or corrupt itself. It catches the error cleanly and reports what went wrong.
- **Independent updates:** HashiCorp and community maintainers can ship AWS or Cloudflare fixes every week without waiting for a new Terraform CLI release.
- **Language freedom:** Because Core and plugins talk over a standard RPC protocol, anyone can write a provider in any language that speaks that protocol (most use Go).

| Component | What It Owns |
|---|---|
| **Terraform Core** (`terraform` binary) | Reads `.tf` files, builds the dependency graph, calculates plan diffs, manages state, and talks to plugins over RPC. |
| **Provider Plugins** (`.terraform/providers/`) | Authenticates to vendor APIs (the web endpoints clouds expose for automation), defines resource & data source schemas, translates HCL into vendor API calls, and can expose provider-defined functions (1.8+). |

### 2b.2: Configuring Providers and Keeping Credentials Safe

Downloading a provider plugin is like installing a banking app: the app is on your phone, but it still needs to know *which account* to connect to. That is what a **`provider` block** configures:

```hcl
provider "aws" {
  region = "us-west-2"
  # NEVER put access_key or secret_key here!
}
```

**Beginner note on credentials:** Never type passwords or API keys inside `.tf` files. If you push that file to GitHub, bots scrape leaked cloud keys in seconds and start mining cryptocurrency on your credit card. Instead, pass credentials outside your code using:

- **Environment variables** (named settings stored in your terminal session, like `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY`),
- **Shared credentials files** kept outside the Git repo (like `~/.aws/credentials`), or
- **Dynamic workload identity (OIDC)** where HCP Terraform or your cloud issues temporary, short-lived tokens per run (Objective 8).

Two rules to remember about `provider` blocks:

- **No resource references inside `provider` blocks:** Terraform has to wake up and configure the provider *before* it can create any resources, so a `provider` block can only use static values, input variables, or locals computed from inputs.
- **Inheritance into modules:** Child modules automatically inherit the root module's default (non-aliased) provider configuration.

### 2b.3: Provider Aliases (`alias` and `provider`)

**Scenario:** Your company keeps European customer data in `eu-west-1` (Ireland) for privacy compliance, while hosting its US marketing site in `us-east-1` (Virginia). You want to manage both from one Terraform project.

How do you tell Terraform which AWS block goes where? You add an **`alias`** to your extra `provider` block, then point specific resources to it using `provider = <TYPE>.<ALIAS>`.

### 2b.4: Hands-On Lab: Seeing Provider Aliases Inside State

- **Directory:** [examples/02-provider-aliases/](./examples/02-provider-aliases/main.tf)
- **Validation status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`

You do not need two AWS regions to see how Terraform tracks aliases. We can test it locally with `hashicorp/random`:

```hcl
terraform {
  required_version = ">= 1.12.0"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "random" {}

provider "random" {
  alias = "pet_only"
}

resource "random_string" "default_example" {
  length = 6
}

resource "random_pet" "aliased_example" {
  provider = random.pet_only
}
```

Run `cd examples/02-provider-aliases && terraform init && terraform apply`, then peek at `terraform.tfstate`:

- `random_string.default_example` shows: `"provider": "provider[\"registry.terraform.io/hashicorp/random\"]"`
- `random_pet.aliased_example` shows: `"provider": "provider[\"registry.terraform.io/hashicorp/random\"].pet_only"`

State remembers the exact provider configuration (including the alias!) that created every single resource. Clean up with `terraform destroy`.

**Common mistakes to avoid:**

- Thinking providers are bundled inside the `terraform` executable. Every provider is downloaded during `terraform init`.
- Hardcoding keys in `provider` blocks "just for testing". Those "temporary" keys always end up in Git history.

### 2b.5: Mini-Quiz: How Terraform Uses Providers

*Original certification-style practice questions.*

**O2-MQ04** `[true-false]`
Terraform Core communicates with provider plugins as separate processes over an RPC (gRPC) interface.
- A. True
- B. False

**O2-MQ05** `[single]`
A child module needs to deploy resources into a second AWS region different from the root module's default region. What is the recommended pattern?
- A. Hardcode a second `provider "aws"` block with credentials inside the child module.
- B. Define an aliased `provider "aws"` in the root module and pass it to the child using the `providers` map in the `module` block.
- C. Edit `terraform.tfstate` after `apply` to change the region string.

**O2-MQ06** `[single]`
Which practice is recommended for supplying credentials to a cloud provider?
- A. Hardcode `access_key` and `secret_key` directly in `provider.tf`.
- B. Use environment variables, shared credentials profiles, or dynamic workload identity credentials.
- C. Store credentials in a committed `locals` block.

<details>
<summary>Show answers</summary>

- **O2-MQ04: A (True)**
  - **Why it's correct:** Running plugins as separate processes over RPC isolates failures and allows providers to be versioned independently of Terraform Core.
  - **Why B is wrong:** Providers are not compiled into the Core binary.
- **O2-MQ05: B**
  - **Why it's correct:** Defining aliased providers in the root module and mapping them via `providers = { aws = aws.west }` keeps child modules reusable.
  - **Why the others are wrong:** **A.** Breaks module reusability and multi-instance modules. **C.** Never hand-edit state.
- **O2-MQ06: B**
  - **Why it's correct:** External credential chains keep secrets out of Git history.
  - **Why the others are wrong:** **A & C.** Hardcoding secrets in `.tf` files leaks them into version control.

</details>

---

## Objective 2c: Write Terraform configuration using multiple providers

*Sources: [Provider Requirements (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/providers/requirements), [Provider Block Reference (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/block/provider)*

### 2c.1: Connecting Two Different Platforms in One Run

**Scenario:** You launch a new web server on AWS, wait for AWS to hand it a public IP address (like `203.0.113.10`), and then need to point `app.mycompany.com` to that IP address in Cloudflare (a DNS service that translates human domain names into IP addresses).

With Terraform, both providers live side by side in the same configuration. When the Cloudflare DNS record references `aws_instance.app.public_ip`, Terraform automatically spots the link (**implicit dependency**). It creates the AWS server first, waits for AWS to return the IP address, and only then creates the Cloudflare DNS record.

**Cloud orchestration example** (`🧪 syntax-only`: requires AWS and Cloudflare providers, credentials via `AWS_PROFILE` / `CLOUDFLARE_API_TOKEN`, AWS EC2 runtime cost, clean up via `terraform destroy`):

```hcl
terraform {
  required_version = ">= 1.12.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.0"
    }
  }
}

provider "aws" {
  region = "us-west-2"
}

provider "cloudflare" {
  # Reads CLOUDFLARE_API_TOKEN from your environment
}

resource "aws_instance" "app" {
  ami           = var.ami_id
  instance_type = "t3.micro"
}

resource "cloudflare_record" "app_dns" {
  zone_id = var.zone_id
  name    = "app"
  content = aws_instance.app.public_ip # Cross-provider implicit dependency
  type    = "A"
  ttl     = 60
}
```

### 2c.2: Handling Provider Name Collisions

What happens if your company uses two providers that share the same short name, such as the official `hashicorp/aws` and an internal fork `mycompany/aws`? You cannot give both the local name `aws`.

The fix is simple: give each one a unique **local name** in `required_providers` (HashiCorp recommends combining namespace and type with a hyphen, like `hashicorp-aws` and `mycompany-aws`), then tell each resource which one to use via the `provider` meta-argument.

> **Watch out for this common mistake:** You do **not** rename the resource type itself! The resource block is still `resource "aws_instance" "example"` (because the provider defines that resource type name). You attach your custom local name using `provider = hashicorp-aws`.

```hcl
terraform {
  required_version = ">= 1.12.0"

  required_providers {
    hashicorp-aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    mycompany-aws = {
      source  = "mycompany/aws"
      version = "~> 1.0"
    }
  }
}

provider "hashicorp-aws" {
  region = "us-east-1"
}

resource "aws_instance" "example" {
  provider      = hashicorp-aws
  ami           = var.ami_id
  instance_type = "t3.micro"
}
```

### 2c.3: Multi-Account Aliasing and Passing Providers to Modules

**Scenario:** Your security team separates logging into two AWS accounts: Account A (`us-east-1`) for application logs and Account B (`us-west-2`) for disaster-recovery archives. Using provider aliases keeps credentials separate, and passing an alias into a child module via the plural `providers` map lets you reuse the exact same module in either account.

**Cloud pattern** (`🧪 syntax-only`: requires AWS provider with two profiles `account-a-profile` and `account-b-profile` in `~/.aws/credentials`, nominal S3 storage cost, clean up via `terraform destroy`):

```hcl
terraform {
  required_version = ">= 1.12.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "aws" {
  alias   = "account_a"
  region  = "us-east-1"
  profile = "account-a-profile"
}

provider "aws" {
  alias   = "account_b"
  region  = "us-west-2"
  profile = "account-b-profile"
}

resource "random_id" "suffix" {
  byte_length = 4
}

resource "aws_s3_bucket" "logs_a" {
  provider = aws.account_a
  bucket   = "myapp-logs-account-a-${random_id.suffix.hex}"
}

resource "aws_s3_bucket" "logs_b" {
  provider = aws.account_b
  bucket   = "myapp-logs-account-b-${random_id.suffix.hex}"
}

module "shared_vpc" {
  source = "./modules/vpc"
  providers = {
    aws = aws.account_b
  }
}
```

### 2c.4: Hands-On Lab: Orchestrating Three Providers Locally

- **Directory:** [examples/02-multi-provider/](./examples/02-multi-provider/main.tf)
- **Validation status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`

Let us practice cross-provider orchestration right on your laptop using three real Registry providers: `hashicorp/random` (picks a pet name), `hashicorp/time` (records a timestamp), and `hashicorp/local` (writes both into a file):

```hcl
terraform {
  required_version = ">= 1.12.0"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.12"
    }
  }
}

resource "random_pet" "name" {}

resource "time_static" "created_at" {}

resource "local_file" "metadata" {
  content  = "Resource '${random_pet.name.id}' was provisioned at ${time_static.created_at.rfc3339}"
  filename = "${path.module}/metadata.txt"
}
```

Run `cd examples/02-multi-provider && terraform init && terraform apply`. Open `metadata.txt` to see the combined result, then inspect `terraform.tfstate`: inside `local_file.metadata`, Terraform automatically recorded both `random_pet.name` and `time_static.created_at` in its `dependencies` list. Clean up with `terraform destroy`.

### 2c.5: Mini-Quiz: Multiple Providers

*Original certification-style practice questions.*

**O2-MQ07** `[true-false]`
Referencing an attribute from a resource managed by a different provider creates an implicit dependency in Terraform's dependency graph.
- A. True
- B. False

**O2-MQ08** `[single]`
Two providers from different namespaces share the same type name. How do you distinguish them in the same module?
- A. Give each provider a unique local name in `required_providers` and reference it with the `provider` meta-argument.
- B. Prefix every resource type string with the namespace name.
- C. Limit every Terraform module to one provider only.

**O2-MQ09** `[multi(2)]`
Which two methods are recommended ways to authenticate a provider without hardcoding secrets? (**Select TWO**)
- A. Hardcoding static keys inside the `provider` block.
- B. Setting provider environment variables (for example `AWS_ACCESS_KEY_ID`).
- C. Using a shared credentials profile file (for example `~/.aws/credentials`).
- D. Reading credentials from a downstream managed resource attribute.

<details>
<summary>Show answers</summary>

- **O2-MQ07: A (True)**
  - **Why it's correct:** Terraform traces references across providers in the same graph so the upstream resource is created first.
  - **Why B is wrong:** Cross-provider dependencies do not require manual `depends_on` when an attribute reference exists.
- **O2-MQ08: A**
  - **Why it's correct:** Unique local names in `required_providers` paired with `provider = <local_name>` resolve collisions cleanly.
  - **Why the others are wrong:** **B.** Resource type names are defined by the provider and cannot be renamed. **C.** Terraform explicitly supports multiple providers in one module.
- **O2-MQ09: B, C**
  - **Why it's correct:** Environment variables (B) and shared credentials profiles (C) keep secrets out of `.tf` files.
  - **Why the others are wrong:** **A.** Leaks secrets into Git. **D.** Provider configs cannot depend on resources created in the same run.

</details>

---

## Objective 2d: Explain how Terraform uses and manages state

*Sources: [Purpose of Terraform State (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/purpose), [State Locking (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/locking), [Backend Type: s3 (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/s3), [Backend Type: local (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/local)*

### 2d.1: Why Terraform Needs a State File

> Terraform state is Terraform's memory. Lose it and Terraform does not forget HCL. It forgets what it owns. That is how a quiet Tuesday becomes an incident.

Without a state file (`terraform.tfstate`), Terraform has no reliable way to tell which real-world server in your AWS account belongs to `resource "aws_instance" "web"` in your folder. Early Terraform prototypes tried using cloud tags instead, and immediately ran into a wall: not every cloud resource even supports tags.

State solves four critical jobs:

1. **Mapping code to reality:** State links each logical address in your `.tf` files (`aws_instance.web`) to a real-world object ID (`i-0123456789abcdef0`). Terraform expects a strict one-to-one mapping.
2. **Remembering dependencies for safe deletion:** Suppose you delete a firewall rule block from `main.tf`. Because the block is gone from your code, Terraform cannot read your `.tf` files to see which server was using that firewall rule. State stores a `dependencies` list so Terraform destroys objects in the safe reverse order instead of crashing with "firewall rule still in use".
3. **Performance (caching):** Querying 2,000 cloud resources from scratch on every run takes a long time. State caches resource attributes, and when you know nothing changed externally, you can pass `-refresh=false` to plan quickly from that cache.
4. **Team collaboration:** Moving state out of your laptop into a shared remote backend lets your whole team manage the same infrastructure safely.

### 2d.2: What Is Inside `terraform.tfstate`?

State is stored as plain JSON. Five fields matter most for the exam:

- **`version`:** The JSON schema version of the state format (currently `4`).
- **`terraform_version`:** The exact Terraform CLI version that wrote this file.
- **`serial`:** A counter (`1`, `2`, `3`...) that ticks upward every time Terraform writes a new state snapshot. **Exam trap:** `serial` versions state snapshots and helps catch stale uploads; it is **not** the state locking mechanism.
- **`lineage`:** A unique random ID (**UUID**) assigned the very first time a state file is created. Think of it as a birth certificate. If you accidentally try to push an unrelated project's state file into your production workspace, Terraform spots the mismatched `lineage` and blocks the disaster.
- **`outputs` and `resources`:** Every root output, provider address, `dependencies` array, and resource attribute, **including passwords and secrets in plain text**.

> **Golden rule:** Never open `terraform.tfstate` to edit it by hand. Use `terraform state` subcommands or declarative blocks (`moved`, `removed`, `import`).

### 2d.3: Backends, Concurrency, and State Locking

**Scenario:** Alice and Bob both manage the same AWS project from their laptops. They share a remote state file in an S3 bucket (AWS's cloud file storage), but nobody turned on locking. At 10:02 AM, Alice runs `terraform apply` to add Server B. At 10:02 AM, Bob runs `terraform apply` to add Server C. Alice finishes first and writes `[Server A, Server B]` to S3. Three seconds later, Bob finishes and overwrites S3 with `[Server A, Server C]`. Server B is still running in AWS racking up bills, completely **orphaned** because Terraform forgot it exists.

**State locking** stops that race condition cold. Before any operation that could write state (including `plan` with default refresh, `apply`, and `destroy`), Terraform puts a lock on the state. When Bob runs `apply` while Alice holds the lock, Terraform immediately stops Bob with `Error acquiring the state lock` until Alice finishes.

| Backend | Locking Support | How It Locks |
|---|---|---|
| `local` (default) | Single host only | Locks `terraform.tfstate` on your own machine using OS system APIs. Cannot coordinate across different teammates' laptops. |
| `s3` | Yes (opt-in) | **Terraform 1.12 standard:** set `use_lockfile = true` so Terraform creates a native `.tflock` object right inside the S3 bucket (no extra AWS service required). |
| `gcs` | Yes | Native Google Cloud Storage object locks. |
| `azurerm` | Yes | Native Azure Blob Storage leases. |
| `consul` | Yes | Native Consul sessions and locks. |
| HCP Terraform (`cloud` block) | Yes | Built-in encrypted storage, automatic locking, and remote runs. |

> **Deprecated pattern (recognise and avoid):** Before Terraform 1.10, S3 locking required provisioning a separate AWS DynamoDB database table and setting `dynamodb_table = "terraform-locks"`. In Terraform 1.12, `dynamodb_table` emits a deprecation warning telling you to switch to `use_lockfile = true`.

**Modern S3 backend example** (`🧪 syntax-only`: requires an existing AWS S3 bucket, IAM credentials with `s3:GetObject`/`PutObject`/`DeleteObject`, nominal S3 storage cost, clean up by emptying/deleting the bucket):

```hcl
terraform {
  required_version = ">= 1.12.0"

  backend "s3" {
    bucket       = "my-terraform-state"
    key          = "prod/network/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
```

**Four backend rules the exam loves:**

- Only **one** `backend` block is allowed per configuration.
- `backend` and `cloud` blocks are **mutually exclusive**. Put both in the same project and `terraform init` fails with an error.
- You **cannot** use variables (`var.*`), locals, or resource references inside a `backend` block (Terraform has to configure the backend before it can evaluate variables). Use `-backend-config` partial configuration instead (Objective 6).
- Changing backends is never handled by `terraform apply`. You must run `terraform init -migrate-state` (to copy existing state to the new backend) or `terraform init -reconfigure` (to switch cleanly without copying).
- Local state saves a `terraform.tfstate.backup` file before overwriting existing local state. Remote backends do **not** write a local `terraform.tfstate.backup` on normal applies; enable remote versioning (like S3 bucket versioning) instead.

### 2d.4: Secrets Inside State

Even if you mark an input variable or output as `sensitive = true`, Terraform only hides it from your terminal screen. The raw secret is still written in **plain-text JSON** inside `terraform.tfstate`.

That is why you must:

- Never commit `terraform.tfstate` to Git (and if someone ever pushes it to a public repo, **rotate every exposed credential first**, before worrying about Git history!).
- Store shared state in an encrypted, access-controlled remote backend.
- Use **ephemeral values (1.10+)** and **write-only arguments (1.11+)** so secrets never enter state or plan files at all (covered fully in Objective 4h).

### 2d.5: Hands-On Lab: State File Autopsy

- **Directory:** [examples/02-state-autopsy/](./examples/02-state-autopsy/main.tf)
- **Validation status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`

```hcl
terraform {
  required_version = ">= 1.12.0"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

provider "random" {}
provider "local" {}

resource "random_pet" "server_name" {
  length    = 2
  separator = "-"
}

resource "local_file" "inventory" {
  content  = "Server name is: ${random_pet.server_name.id}"
  filename = "${path.module}/inventory.txt"
}

output "pet_name" {
  value = random_pet.server_name.id
}
```

**Try it yourself:**

1. Run `cd examples/02-state-autopsy && terraform init && terraform apply`.
2. Open `terraform.tfstate` to read (do not edit!). Look for these exact landmarks:

```json
{
  "version": 4,
  "terraform_version": "1.12.x",
  "serial": 1,
  "lineage": "00000000-0000-0000-0000-000000000000",
  "resources": [
    {
      "mode": "managed",
      "type": "local_file",
      "name": "inventory",
      "provider": "provider[\"registry.terraform.io/hashicorp/local\"]",
      "instances": [
        {
          "dependencies": [
            "random_pet.server_name"
          ]
        }
      ]
    }
  ]
}
```

3. Notice `serial` (`1`), `lineage` (UUID), the fully qualified `provider` string, and the `dependencies` array linking `local_file.inventory` back to `random_pet.server_name`.
4. Clean up with `terraform destroy`.

### 2d.6: Mini-Quiz: State, Locking, and Backends

*Original certification-style practice questions.*

**O2-MQ10** `[true-false]`
Terraform automatically encrypts sensitive resource attributes inside local `terraform.tfstate` files by default.
- A. True
- B. False

**O2-MQ11** `[single]`
In Terraform 1.12, which `backend "s3"` setting enables S3-native state locking without creating a DynamoDB table?
- A. `dynamodb_table = "terraform-locks"`
- B. `use_lockfile = true`
- C. `local_lock = true`
- D. `encrypt = true`

**O2-MQ12** `[single | command]`
Which command initializes a newly configured S3 backend and copies your existing local state into it?
- A. `terraform apply`
- B. `terraform plan -migrate-state`
- C. `terraform init -migrate-state`

<details>
<summary>Show answers</summary>

- **O2-MQ10: B (False)**
  - **Why it's correct:** Local `terraform.tfstate` is plaintext JSON. Use encrypted remote backends and ephemeral/write-only features to protect secrets.
  - **Why A is wrong:** Even attributes marked `sensitive` are written in plaintext to state.
- **O2-MQ11: B**
  - **Why it's correct:** `use_lockfile = true` enables S3-native `.tflock` locking.
  - **Why the others are wrong:** **A.** `dynamodb_table` is deprecated in Terraform 1.12 and requires DynamoDB. **C.** Not a valid argument. **D.** `encrypt` enables encryption at rest, not locking.
- **O2-MQ12: C**
  - **Why it's correct:** Backend changes and state migration are handled by `terraform init -migrate-state`.
  - **Why the others are wrong:** **A & B.** Neither `apply` nor `plan` initializes or migrates backends.

</details>

---

## How HashiCorp Can Test This

1. **Pessimistic version constraint math (`~>`):** Count the digits! `~> 5.0` allows `5.9.0` (blocks `6.0`), while `~> 5.0.1` allows `5.0.9` (blocks `5.1.0`).
2. **Lock file vs. `.terraform/` folder:** Commit `.terraform.lock.hcl`; ignore `.terraform/`. Changing a version constraint needs `terraform init -upgrade`, never manual edits to the lock file.
3. **Local backend locking nuance:** The `local` backend **does** lock state on one computer using OS system APIs; it simply does not provide **shared** locking across a team.
4. **`serial` vs. `lineage` vs. locking:** `serial` counts snapshot versions; `lineage` is the unique state-history UUID; backends handle locking. Do not fall for distractors claiming `serial` locks state.
5. **S3 locking on Terraform 1.12:** Pick `use_lockfile = true` as the modern S3-native option and treat `dynamodb_table` as deprecated.
6. **`cloud` vs. `backend`:** Mutually exclusive inside `terraform {}`. Having both triggers an error on `terraform init`.
7. **State leak emergency:** If `terraform.tfstate` is pushed to a public repo, the **first** action is rotating all exposed credentials, not running `terraform destroy` or editing `.gitignore`.

---

## Objective 2 Quiz

*These are original certification-style practice questions aligned to Terraform 1.12. Record your answers before opening **Show answers**.*

**O2-Q01** `[true-false]`
A Terraform provider plugin can be written in any programming language as long as the plugin binary implements Terraform's RPC (gRPC) plugin protocol.
- A. True
- B. False

*Source: [How Terraform Works with Plugins](https://developer.hashicorp.com/terraform/plugin/how-terraform-works)*

**O2-Q02** `[true-false]`
If a root module omits a `required_providers` block, Terraform refuses to download any providers and requires every plugin to be installed manually beforehand.
- A. True
- B. False

*Source: [Provider Requirements (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/providers/requirements)*

**O2-Q03** `[single | scenario]`
Your `.terraform.lock.hcl` file pins `hashicorp/random` at `3.5.1`. You edit `required_providers` to `version = "~> 3.6.0"` and run `terraform init` (without `-upgrade`). Version `3.6.3` is available on the Registry. What happens?
- A. Terraform silently downloads `3.6.3` and rewrites `.terraform.lock.hcl`.
- B. Terraform keeps using `3.5.1` and ignores the new constraint.
- C. Terraform fails with an error because the locked version `3.5.1` does not match `~> 3.6.0`, and instructs you to run `terraform init -upgrade`.
- D. Terraform prompts interactively to pick between `3.5.1` and `3.6.3`.

*Source: [Dependency Lock File (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/files/dependency-lock)*

**O2-Q04** `[single | scenario]`
You need to manage resources in two different AWS accounts from one root Terraform configuration. What is the recommended approach?
- A. Define two `terraform` blocks, each with a different `required_providers` block.
- B. Define one `provider "aws"` block and pass an `account_id` argument on every resource.
- C. Define multiple `provider "aws"` blocks with distinct `alias` values and select them using the `provider` meta-argument on resources.
- D. Use `terraform workspace select` to switch AWS accounts automatically.

*Source: [Provider Block Reference (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/block/provider)*

**O2-Q05** `[single]`
What is the main reason you should never manually edit `terraform.tfstate`?
- A. The file is encrypted by default and cannot be opened in a text editor.
- B. Manual edits can corrupt the JSON or break the mapping between configuration addresses and real-world objects, causing orphaned or accidentally destroyed resources.
- C. Editing state requires a paid HCP Terraform licence.
- D. Terraform overwrites the file from scratch during every `terraform fmt`.

*Source: [Purpose of Terraform State (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/purpose)*

**O2-Q06** `[multi(3)]`
Which three remote backends support shared state locking for team workflows in Terraform 1.12? (**Select THREE**)
- A. `local`
- B. `s3` (with `use_lockfile = true`)
- C. `gcs`
- D. `azurerm`
- E. `inmem` (non-persistent testing backend)

*Source: [Backend Types (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend)*

**O2-Q07** `[true-false]`
When using a remote backend such as S3, `terraform state pull` reads from a cached local `.terraform/terraform.tfstate` file instead of contacting the remote backend.
- A. True
- B. False

*Source: [Command: state pull (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/state/pull)*

**O2-Q08** `[single | code]`
Consider this configuration:

```hcl
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
}

resource "aws_instance" "web" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"
}
```

How does Terraform ensure `data.aws_ami.ubuntu` is read before `aws_instance.web` is created?
- A. You must add `depends_on = [data.aws_ami.ubuntu]` explicitly.
- B. The AWS provider always executes every block sequentially in alphabetical order.
- C. Terraform's dependency graph detects the attribute reference `data.aws_ami.ubuntu.id` and creates an implicit dependency.
- D. Data sources only execute after all managed resources finish creating.

*Source: [Resource Dependencies (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/resources/behavior#resource-dependencies)*

**O2-Q09** `[single]`
When you delete a `resource` block from your `.tf` files and run `terraform apply`, how does Terraform determine the safe deletion order for that resource and any related resources?
- A. It reads the dependency metadata stored inside the Terraform state file.
- B. It asks the cloud provider to guess the deletion order automatically.
- C. It prompts the operator interactively to rank resources for deletion.
- D. It deletes resources in reverse alphabetical order by local name.

*Source: [Purpose of Terraform State (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/purpose)*

**O2-Q10** `[true-false]`
When using a remote backend such as S3, Terraform automatically creates a local `terraform.tfstate.backup` file in your working directory before every remote state write.
- A. True
- B. False

*Source: [Backend Type: local (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/local)*

**O2-Q11** `[single | scenario]`
An engineer accidentally pushes `terraform.tfstate` containing database passwords to a public GitHub repository. What is the most urgent security action to take first?
- A. Run `terraform fmt` to reformat the repository.
- B. Run `terraform destroy` immediately to delete all production infrastructure.
- C. Rotate all exposed secrets and credentials that appeared in the state file.
- D. Add `*.tfstate` to `.gitignore` and leave the existing credentials active.

*Source: [Sensitive Data in State (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/sensitive-data)*

**O2-Q12** `[multi(3)]`
Which three are valid, recommended ways to supply credentials to a Terraform provider? (**Select THREE**)
- A. Hardcoding static API keys inside the `provider` block.
- B. Setting provider environment variables (for example `AWS_ACCESS_KEY_ID`).
- C. Using a shared credentials file (for example `~/.aws/credentials`).
- D. Referencing a resource attribute created during the same run inside the `provider` block.
- E. Using dynamic workload identity (OIDC) credentials in HCP Terraform.

*Source: [Provider Block Reference (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/block/provider)*

**O2-Q13** `[single]`
What is the purpose of the `lineage` field in a Terraform state file?
- A. Records the username of the last person who ran `terraform apply`.
- B. Stores a unique UUID generated when the state is created, preventing accidental overwrites with state from an unrelated configuration.
- C. Records the version of the Terraform CLI binary.
- D. Stores a checksum of all `.tf` files in the working directory.

*Source: [State Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state)*

**O2-Q14** `[true-false]`
To move state from the `local` backend to an `s3` backend, simply add the `backend "s3"` block and run `terraform apply`; Terraform migrates the state automatically during `apply`.
- A. True
- B. False

*Source: [Command: init (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/init)*

**O2-Q15** `[single]`
What happens if a Terraform configuration defines both a `cloud` block and a `backend` block inside `terraform {}`?
- A. The `backend` block wins and the `cloud` block is ignored.
- B. The `cloud` block wins and the `backend` block is ignored.
- C. `terraform init` fails with an error because `cloud` and `backend` are mutually exclusive.
- D. Terraform stores state in `backend` and runs plans in `cloud` simultaneously.

*Source: [Terraform Block Reference (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/block/terraform)*

**O2-Q16** `[single]`
What is the role of the `serial` field inside `terraform.tfstate`?
- A. It acts as the distributed state lock preventing concurrent applies across a team.
- B. It is a monotonically increasing integer that versions state snapshots on each write.
- C. It stores the total number of managed resources currently deployed.
- D. It specifies the required minimum Terraform CLI version.

*Source: [State Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state)*

**O2-Q17** `[single | scenario]`
Your team upgrades to Terraform 1.12 and wants S3 state locking without the deprecation warning emitted by `dynamodb_table`. Which change should you make to `backend "s3"`?
- A. Remove `dynamodb_table` and add `use_lockfile = true`.
- B. Replace `dynamodb_table` with `lock_mode = "s3"`.
- C. Remove `dynamodb_table` because S3 enables locking automatically with no argument.
- D. Keep `dynamodb_table` and add `deprecated = false`.

*Source: [Backend Type: s3 (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/s3)*

**O2-Q18** `[single | code]`
You declare a custom local name `corp-aws` for `mycompany/aws` in `required_providers` to avoid colliding with `hashicorp/aws`. How do you assign an `aws_instance` resource to `corp-aws`?
- A. Write `resource "corp-aws_instance" "web" {}`
- B. Write `resource "aws_instance" "web" { provider = corp-aws }`
- C. Write `resource "mycompany/aws_instance" "web" {}`
- D. Write `resource "aws_instance" "web" { source = "mycompany/aws" }`

*Source: [Provider Requirements (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/providers/requirements)*

**O2-Q19** `[single | compare]`
Which responsibility belongs to **Terraform Core** rather than a provider plugin?
- A. Authenticating to the AWS EC2 API.
- B. Translating an `aws_instance` block into an EC2 `RunInstances` HTTP call.
- C. Parsing HCL configuration files, building the dependency graph, and calculating the execution plan diff.
- D. Implementing provider-specific resource schemas.

*Source: [How Terraform Works with Plugins](https://developer.hashicorp.com/terraform/plugin/how-terraform-works)*

**O2-Q20** `[single]`
What is the fully qualified source address equivalent to `source = "hashicorp/aws"` in `required_providers`?
- A. `github.com/hashicorp/aws`
- B. `registry.terraform.io/hashicorp/aws`
- C. `app.terraform.io/hashicorp/aws`
- D. `plugins.hashicorp.com/aws`

*Source: [Provider Requirements (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/providers/requirements)*

**O2-Q21** `[single | code]`
Which version constraint allows `5.2.0` and `5.9.1`, but rejects `6.0.0`?
- A. `">= 5.0"`
- B. `"~> 5.0.0"`
- C. `"~> 5.0"`
- D. `"= 5.0"`

*Source: [Version Constraints (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/version-constraints)*

**O2-Q22** `[single | scenario]`
Your root module declares `provider "aws" { alias = "eu"; region = "eu-west-1" }`. How do you pass this provider to a child module `module "app"` so the child uses `eu-west-1` as its default `aws` provider?
- A. Add `provider = aws.eu` inside the `module "app"` block.
- B. Add `providers = { aws = aws.eu }` inside the `module "app"` block.
- C. Set `region = "eu-west-1"` inside the child module's own `provider "aws"` block.
- D. Run `terraform apply -provider=aws.eu`.

*Source: [Providers Within Modules (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/modules/develop/providers)*

**O2-Q23** `[true-false]`
The default `local` backend locks `terraform.tfstate` on the local machine using operating system APIs, even though it does not provide shared locking across multiple team members' machines.
- A. True
- B. False

*Source: [Backend Type: local (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/local)*

**O2-Q24** `[single | command]`
You relax a provider version constraint in `required_providers` from `"~> 3.5.0"` to `"~> 3.6.0"`. Which command updates `.terraform.lock.hcl` to the newest matching `3.6.x` release?
- A. `terraform apply -upgrade`
- B. `terraform providers update`
- C. `terraform init -upgrade`
- D. `terraform validate -upgrade`

*Source: [Command: init (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/init)*

**O2-Q25** `[multi(2)]`
Why does Terraform cache managed resource attributes inside the state file? (**Select TWO**)
- A. To improve performance on large infrastructures instead of crawling every provider API blindly.
- B. To allow operators to run plans with `-refresh=false` when they intentionally want to rely on cached state.
- C. To permanently replace cloud provider APIs so Terraform never needs network access after the first apply.
- D. To automatically encrypt all cloud databases at rest.

*Source: [Purpose of Terraform State (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/purpose)*

<details>
<summary>Show answers</summary>

### Objective 2 Answer Key

**O2-Q01: A (True)**
- **Why it's correct:** Terraform Core talks to provider plugins over a standard RPC (gRPC) protocol, so a plugin can be written in any language that speaks that protocol (even though most providers are written in Go).
- **Why B is wrong:** Terraform does not require providers to be written exclusively in Go.

**O2-Q02: B (False)**
- **Why it's correct:** For official HashiCorp providers (like `aws` or `local`), Terraform can guess `registry.terraform.io/hashicorp/<type>` and still download them during `terraform init`. Writing `required_providers` is still best practice and is required for third-party providers.
- **Why A is wrong:** Leaving out `required_providers` does not force manual plugin installation for official HashiCorp providers.

**O2-Q03: C**
- **Why it's correct:** During a normal `terraform init`, Terraform respects `.terraform.lock.hcl`. Because the locked `3.5.1` does not satisfy your new `~> 3.6.0` rule, Terraform stops with an error and tells you to run `terraform init -upgrade`.
- **Why the others are wrong:**
  - **A.** Plain `init` never silently upgrades a locked provider behind your back.
  - **B.** Terraform will never ignore a version constraint you wrote in `required_providers`.
  - **D.** `init` does not show an interactive menu to pick provider versions.

**O2-Q04: C**
- **Why it's correct:** Defining two `provider "aws"` blocks with distinct `alias` names lets each block point to a different account, and `provider = aws.<alias>` tells each resource which account to use.
- **Why the others are wrong:**
  - **A.** You do not duplicate `required_providers` blocks to manage multiple accounts.
  - **B.** Resources do not have a universal `account_id` meta-argument.
  - **D.** Workspaces separate state files, not AWS account credentials.

**O2-Q05: B**
- **Why it's correct:** `terraform.tfstate` is Terraform's map linking your `.tf` blocks to real cloud IDs. A broken edit can make Terraform lose track of real servers (orphaning them) or unexpectedly destroy live infrastructure.
- **Why the others are wrong:**
  - **A.** Local state is plain-text JSON, so anyone *can* open it, which is why discipline matters.
  - **C.** No paid licence is involved.
  - **D.** `terraform fmt` only formats `.tf`/`.tfvars` files; it never touches state.

**O2-Q06: B, C, D**
- **Why it's correct:** `s3` (with `use_lockfile = true`), `gcs`, and `azurerm` are all remote backends that support shared state locking so teammates cannot overwrite each other's state.
- **Why the others are wrong:**
  - **A.** The `local` backend only locks state on your single computer using OS system APIs; it cannot coordinate across a team's laptops.
  - **E.** `inmem` is a non-persistent testing backend, not a shared remote backend.
- **Exam insight:** On Terraform 1.12, S3 locking uses `use_lockfile = true`; treat `dynamodb_table` as deprecated.

**O2-Q07: B (False)**
- **Why it's correct:** `terraform state pull` connects directly to your remote backend (like S3 or HCP Terraform) and downloads the latest authoritative state to your terminal.
- **Why A is wrong:** It does not read from a stale local cache file.

**O2-Q08: C**
- **Why it's correct:** Because `aws_instance.web` references `data.aws_ami.ubuntu.id`, Terraform's dependency graph automatically knows it must look up the AMI first before creating the server.
- **Why the others are wrong:**
  - **A.** You do not need `depends_on` when an attribute reference already connects the two blocks.
  - **B.** Terraform orders work by dependencies, never alphabetically.
  - **D.** Data sources are normally read during `plan` (or before dependent resources during `apply`).

**O2-Q09: A**
- **Why it's correct:** Once you delete a `resource` block from your `.tf` files, the code no longer shows what depended on it. Terraform checks the `dependencies` list saved inside `terraform.tfstate` so it can delete dependent objects first in the safe reverse order.
- **Why the others are wrong:**
  - **B.** Cloud APIs will simply reject deleting a resource that is still in use rather than reordering your deletes.
  - **C & D.** Terraform never asks you to rank deletions interactively or deletes alphabetically.

**O2-Q10: B (False)**
- **Why it's correct:** Only the `local` backend creates a local `terraform.tfstate.backup` file before overwriting an existing local state file. Remote backends like S3 rely on remote storage versioning (such as S3 bucket versioning) instead.
- **Why A is wrong:** Remote backends do not write local `.backup` state files on normal applies.

**O2-Q11: C**
- **Why it's correct:** Once a state file hits a public GitHub repo, assume automated bots have already copied every password and API key inside it. Rotating those credentials immediately stops attackers from using them.
- **Why the others are wrong:**
  - **A.** Reformatting files does nothing about leaked passwords.
  - **B.** Running `terraform destroy` takes down production without revoking leaked third-party keys.
  - **D.** Updating `.gitignore` only stops future commits; the leaked credentials are already public.

**O2-Q12: B, C, E**
- **Why it's correct:** Environment variables (B), shared credentials files outside the repo (C), and short-lived OIDC dynamic credentials in HCP Terraform (E) all keep secrets out of your Git repository.
- **Why the others are wrong:**
  - **A.** Hardcoding keys inside `.tf` files leaks them to everyone who reads the repository.
  - **D.** Terraform configures providers *before* creating resources, so a `provider` block cannot read attributes from a resource created in the same run.

**O2-Q13: B**
- **Why it's correct:** `lineage` is a unique ID generated when a state file is first created. Think of it as the state's birth certificate: it stops you from accidentally overwriting one project's state with an unrelated project's state file.
- **Why the others are wrong:**
  - **A.** State files do not track which person ran `apply`.
  - **C.** That is stored in `terraform_version`.
  - **D.** State does not store checksums of your `.tf` files.

**O2-Q14: B (False)**
- **Why it's correct:** Switching from `local` to `s3` is a backend change, so you must run `terraform init -migrate-state` first. `terraform apply` will refuse to run until `init` handles the migration.
- **Why A is wrong:** `apply` manages infrastructure resources; `init` manages backends.

**O2-Q15: C**
- **Why it's correct:** A `cloud` block connects directly to HCP Terraform (handling both state and remote runs), while a `backend` block configures a separate state backend. They cannot be used together, so `terraform init` fails with an error.
- **Why the others are wrong:**
  - **A, B, D.** Terraform never silently ignores one of the blocks or merges them together.

**O2-Q16: B**
- **Why it's correct:** Every time Terraform writes a new state snapshot, it increments `serial` by 1 (`1`, `2`, `3`...). That lets Terraform tell whether one state snapshot is newer than another.
- **Why the others are wrong:**
  - **A.** Locking is performed by the backend (for example S3 `.tflock` files or Azure Blob leases), not by `serial`.
  - **C.** `serial` counts state writes, not the number of deployed resources.
  - **D.** Minimum CLI version is set by `required_version` in the `terraform` block.

**O2-Q17: A**
- **Why it's correct:** In Terraform 1.12, S3 supports native lock files via `use_lockfile = true`, removing the need for a DynamoDB table and eliminating the deprecation warning.
- **Why the others are wrong:**
  - **B & D.** Neither `lock_mode` nor `deprecated` is a real argument in `backend "s3"`.
  - **C.** S3 locking is opt-in; removing `dynamodb_table` without adding `use_lockfile = true` leaves locking turned off.

**O2-Q18: B**
- **Why it's correct:** The provider itself defines the resource type name (`aws_instance`), so that never changes. You link the resource to your custom local name using the `provider = corp-aws` meta-argument.
- **Why the others are wrong:**
  - **A & C.** Changing the resource type string to `corp-aws_instance` or `mycompany/aws_instance` is invalid HCL.
  - **D.** `source` belongs inside `required_providers`, not inside a `resource` block.

**O2-Q19: C**
- **Why it's correct:** Terraform Core handles everything platform-independent: reading HCL files, mapping dependencies, calculating the plan diff, and managing state.
- **Why the others are wrong:**
  - **A, B, D.** Authenticating to AWS, calling AWS EC2 APIs, and defining AWS resource schemas are all handled by the AWS provider plugin.

**O2-Q20: B**
- **Why it's correct:** When you omit the registry hostname, Terraform automatically prepends the public Terraform Registry hostname: `registry.terraform.io/hashicorp/aws`.
- **Why the others are wrong:**
  - **A, C, D.** None of those hostnames is the default public provider registry.

**O2-Q21: C**
- **Why it's correct:** `"~> 5.0"` has two numbers, so the second number can climb (`5.1`, `5.2.0`, `5.9.1`), while the first number (`5`) stays fixed, blocking `6.0.0`.
- **Why the others are wrong:**
  - **A.** `>= 5.0` has no upper limit, so it allows `6.0.0`.
  - **B.** `~> 5.0.0` has three numbers, so it only allows `5.0.x` and rejects `5.2.0`.
  - **D.** `= 5.0` matches version `5.0` only.

**O2-Q22: B**
- **Why it's correct:** A `module` block uses the plural `providers = { aws = aws.eu }` map to pass an aliased provider from the root module into a child module.
- **Why the others are wrong:**
  - **A.** Singular `provider` works on `resource` and `data` blocks, not `module` blocks.
  - **C.** Putting region/provider config inside a child module breaks reusability.
  - **D.** Terraform has no `-provider` command-line flag.

**O2-Q23: A (True)**
- **Why it's correct:** The `local` backend uses your operating system's native file-locking APIs so two terminals on the same laptop cannot corrupt `terraform.tfstate` at once. It just cannot share that lock across different teammates' computers.
- **Why B is wrong:** Claiming the `local` backend has zero locking at all contradicts the official local backend documentation.

**O2-Q24: C**
- **Why it's correct:** `terraform init -upgrade` checks the Registry for the newest plugin versions matching your updated constraints and updates `.terraform.lock.hcl`.
- **Why the others are wrong:**
  - **A, B, D.** Neither `apply -upgrade`, `providers update`, nor `validate -upgrade` exists for upgrading provider plugins.

**O2-Q25: A, B**
- **Why it's correct:** Caching attributes in state avoids slow full-account scans on huge infrastructures (A) and lets you pass `-refresh=false` when you intentionally want to plan quickly from cached data (B).
- **Why the others are wrong:**
  - **C.** Terraform still needs network access to provider APIs whenever it creates, updates, or destroys resources.
  - **D.** Caching attributes in state does not encrypt cloud databases.

</details>

---

## Quick Revision Summary

- **Core vs. Plugins (2b):** Core parses HCL, builds the dependency graph, plans diffs, and manages state. Provider plugins run as separate processes over RPC to handle auth, resource CRUD, data sources, and provider functions.
- **Provider declarations (2a):** Declare plugins in `terraform { required_providers { ... } }` using `[hostname/]namespace/type` and version constraints (`~>`, `>=`, `=`).
- **Lock file (2a):** Commit `.terraform.lock.hcl`; ignore `.terraform/`. Run `terraform init -upgrade` to update locked versions after changing constraints.
- **Multiple providers & aliases (2c):** Declare multiple entries in `required_providers`; use unique local names + `provider = <local_name>` for name collisions; use `alias` + `provider = <type>.<alias>` for multi-region/multi-account; pass aliases to child modules via `providers = { ... }`.
- **State fundamentals (2d):** State maps config addresses to real-world IDs, stores dependencies for safe deletion, and caches attributes. `serial` versions snapshots; `lineage` identifies state history; `local` backend locks via OS system APIs (single host); S3 locking in 1.12 uses `use_lockfile = true` (`dynamodb_table` is deprecated). `cloud` and `backend` are mutually exclusive.

---

## Official References

- [Providers Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/providers)
- [Provider Requirements (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/providers/requirements)
- [Provider Block Reference (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/block/provider)
- [Dependency Lock File (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/files/dependency-lock)
- [How Terraform Works with Plugins](https://developer.hashicorp.com/terraform/plugin/how-terraform-works)
- [Purpose of Terraform State (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/purpose)
- [State Locking (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/locking)
- [Backend Type: local (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/local)
- [Backend Type: s3 (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/backend/s3)

---

> **State, huh?** If `~>` version math, provider aliases, and `terraform.tfstate` made your brain work a little overtime, welcome to the club. The first time I opened a state file, it looked like a wall of angry JSON guarding secrets I was terrified to break. Now you know how Core, plugins, lock files, and state fit together, and that is a huge leap.
>
> **Quick score check:** Objective 2 packs more moving parts than Objective 1. If you scored **below 70%** on the quiz (fewer than 18 out of 25), take a real breather, grab some water, and walk through the lock-file and state-autopsy labs one more time. Even on my first pass I had to circle back on state locking and version constraints before they clicked. With a little repetition, it will click for you too.

Next up: [Objective 3: Core Terraform workflow](./03-Core-Terraform-workflow.md)
