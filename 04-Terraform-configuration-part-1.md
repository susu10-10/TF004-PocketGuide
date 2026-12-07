[← README](./README.md) | [← Previous: Objective 3](./03-Core-Terraform-workflow.md) | [Next: Objective 4 (Part 2): Terraform configuration →](./04-Terraform-configuration-part-2.md)

# Objective 4 (Part 1): Terraform configuration

Objective 4 is the biggest and richest part of the Terraform Associate (004) exam. This is where you stop talking *about* Terraform and start actually *writing* Terraform code: resources, data sources, references, variables, outputs, complex types, expressions, dependencies, custom conditions, and secrets management.

Keep one mental model in mind as you read: **Terraform does not run top to bottom like a shell script.** It reads every `.tf` file in your folder together, builds a dependency graph from your references, validates your inputs and types, and then plans the smallest set of changes needed to bring reality in line with your code.

Because Objective 4 is a lot to absorb in one sitting, we split it into two halves:

- **Part 1 (this chapter):** The foundation blocks (`4a` to `4d`).
- **Part 2 ([04-Terraform-configuration-part-2.md](./04-Terraform-configuration-part-2.md)):** Expressions, functions, `count`/`for_each`/`dynamic`, dependencies & lifecycle (`4f`), custom conditions (`4g`), and sensitive/ephemeral data with Vault (`4h`).

## Learning Objectives (Part 1)

- [**Objective 4a:** Use and differentiate resource and data blocks](#objective-4a-use-and-differentiate-resource-and-data-blocks)
- [**Objective 4b:** Refer to resource attributes and create cross-resource references](#objective-4b-refer-to-resource-attributes-and-create-cross-resource-references)
- [**Objective 4c:** Use variables and outputs](#objective-4c-use-variables-and-outputs)
- [**Objective 4d:** Understand and use complex types](#objective-4d-understand-and-use-complex-types)
- [**How HashiCorp Can Test This (Part 1)**](#how-hashicorp-can-test-this-part-1)
- [**Objective 4 Part 1 Quiz (15 Questions)**](#objective-4-part-1-quiz)
- [**Quick Revision Summary (Part 1)**](#quick-revision-summary-part-1)
- [**Official References**](#official-references)

---

## Objective 4a: Use and differentiate resource and data blocks

*Sources: [Resources (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/resources), [Data Sources (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/data-sources), [Query Data Sources](https://developer.hashicorp.com/terraform/tutorials/configuration-language/data-sources)*

### 4a.1: The `resource` Block (Infrastructure Terraform Owns)

Imagine your team asks you to deploy a new web server in AWS. You want Terraform to create it, update it whenever its settings change, and delete it cleanly when you retire the project. That is what a **`resource` block** declares: *"Terraform owns this object and manages its full Create, Read, Update, and Delete (CRUD) lifecycle."*

```hcl
resource "TYPE" "LOCAL_NAME" {
  # Provider-specific arguments
  argument1 = "value"
  argument2 = 123

  # Optional nested block
  nested_block {
    setting = true
  }
}
```

- **`TYPE`** (first label): Defined by the provider, such as `aws_instance` (an AWS virtual server), `azurerm_storage_account`, or `local_file`.
- **`LOCAL_NAME`** (second label): A nickname you pick to refer to this block inside the same module. It must be unique per resource type in that module, and it does **not** automatically set the real cloud name or tag.
- **Resource address:** Combined as `TYPE.LOCAL_NAME` (for example `aws_instance.web` or `local_file.greeting`). Notice there is **no `resource.` prefix**!

Every `resource` block also accepts Terraform's built-in **meta-arguments**:

- `count` and `for_each`: Create multiple instances from one block.
- `depends_on`: Add an explicit ordering rule when no attribute reference exists.
- `provider`: Pick a non-default (aliased) provider configuration.
- `lifecycle`: Control replacement, deletion protection, ignored changes, and conditions (covered deeply in Part 2).

### 4a.2: The `data` Block (Looking Up What Already Exists)

**Scenario:** Your company's networking team already built the production Virtual Private Cloud (VPC, a private cloud network) in a separate repository, and Ubuntu publishes a fresh OS image (**AMI**, Amazon Machine Image) every month. You do not want your application Terraform code to create or accidentally destroy the company VPC, and you do not want to hardcode an outdated AMI ID.

That is what a **`data` block** (data source) is for. Think of `resource` as *constructing a building you own* and `data` as *checking the address book for a building someone else already built*. Data sources are strictly **read-only**.

```hcl
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}
```

- **When data sources read:** If all query arguments are known during `terraform plan`, Terraform reads the data source during `plan` so you see real values immediately. If an argument depends on a managed resource that has not been created yet, Terraform defers the read until `terraform apply` (shown as `<= read` in the plan).
- **Meta-arguments on `data` blocks:** Supports `count`, `for_each`, `depends_on`, `provider`, and `lifecycle` with `precondition`/`postcondition` only (no `create_before_destroy`, `prevent_destroy`, or `ignore_changes`, because Terraform does not own the lifecycle).

### 4a.3: Required Comparison: `resource` vs. `data`

| Aspect | `resource` Block | `data` Block |
|---|---|---|
| Ownership | Terraform owns and manages the object's full lifecycle | Read-only lookup of existing external information |
| What `terraform apply` does | Creates, updates in place, replaces, or destroys | Reads only (never creates, modifies, or destroys) |
| State file behaviour | Tracked as a managed resource in state | Read result cached in state, but not managed |
| Reference / address syntax | `TYPE.LOCAL_NAME` (for example `aws_instance.web.id`) | `data.TYPE.LOCAL_NAME` (for example `data.aws_ami.ubuntu.id`) |
| `lifecycle` support | All rules (`create_before_destroy`, `prevent_destroy`, `ignore_changes`, `replace_triggered_by`, `precondition`, `postcondition`) | `precondition` and `postcondition` only |

### 4a.4: Hands-On Lab: Resource vs. Data Source

- **Directory:** [examples/04a-resource-vs-data/](./examples/04a-resource-vs-data/main.tf)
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

resource "local_file" "greeting" {
  content  = "Hello, Terraform!"
  filename = "${path.module}/greeting.txt"
}

data "local_file" "read_greeting" {
  filename = local_file.greeting.filename
}

output "file_content" {
  value = data.local_file.read_greeting.content
}
```

**Try it yourself:**

1. `cd examples/04a-resource-vs-data && terraform init && terraform plan`
2. Notice `data.local_file.read_greeting` references `local_file.greeting.filename`, so Terraform knows it must create the file first before reading it during `apply`.
3. Run `terraform apply` and verify `file_content = "Hello, Terraform!"`.
4. Edit `greeting.txt` manually on disk, run `terraform apply`, and watch Terraform restore the managed file and re-read it with the data source. Clean up with `terraform destroy`.

**Common mistakes to avoid:**

- Writing `resource.aws_instance.web.id` instead of `aws_instance.web.id`. Only `data` blocks carry a prefix (`data.TYPE.NAME`).
- Trying to use a `data` block to create a missing object. If the queried object does not exist, a data source fails with an error rather than creating it.

### 4a.5: Mini-Quiz: Resources vs. Data Sources

*Original certification-style practice questions.*

**O4-MQ01** `[true-false]`
A `data` block can create a new cloud resource if no matching resource currently exists.
- A. True
- B. False

**O4-MQ02** `[single]`
Which meta-argument is valid inside a `data` block?
- A. `lifecycle { create_before_destroy = true }`
- B. `depends_on`
- C. `provisioner "local-exec"`
- D. `lifecycle { prevent_destroy = true }`

**O4-MQ03** `[true-false]`
In `resource "aws_instance" "web" {}`, the local name `"web"` automatically sets the AWS `Name` tag on the EC2 instance.
- A. True
- B. False

<details>
<summary>Show answers</summary>

- **O4-MQ01: B (False)**
  - **Why it's correct:** Data sources are strictly read-only. They look up existing information and return an error if nothing matches.
  - **Why A is wrong:** Only a `resource` block creates and manages infrastructure.
- **O4-MQ02: B**
  - **Why it's correct:** `data` blocks support `depends_on`, `count`, `for_each`, `provider`, and `lifecycle` `precondition`/`postcondition`.
  - **Why the others are wrong:** **A, C, D.** `create_before_destroy`, `prevent_destroy`, and `provisioner` only apply to managed `resource` blocks because Terraform does not create or destroy data sources.
- **O4-MQ03: B (False)**
  - **Why it's correct:** `"web"` is only a Terraform-internal nickname used inside your `.tf` files and state. To set an AWS `Name` tag, you must configure `tags = { Name = "web" }`.
  - **Why A is wrong:** Confusing Terraform's local block name with a cloud resource's real name is a classic beginner mix-up.

</details>

---

## Objective 4b: Refer to resource attributes and create cross-resource references

*Sources: [References to Named Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/references), [Resource Addressing (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/state/resource-addressing)*

### 4b.1: Connecting Blocks Together

Suppose you create a random pet name in Resource A and want to write that name inside a file created by Resource B. Instead of hardcoding text, you reference Resource A's exported attribute:

```hcl
resource "random_pet" "server" {}

resource "local_file" "inventory" {
  content  = "Server name: ${random_pet.server.id}"
  filename = "${path.module}/server.txt"
}
```

That single reference (`random_pet.server.id`) does two jobs at once: it passes the real value across blocks, and it automatically tells Terraform's dependency graph to create `random_pet.server` *before* `local_file.inventory` (**implicit dependency**).

### 4b.2: Named Value Prefixes Cheat Sheet

Whenever you read someone else's Terraform code, the prefix before the first dot tells you immediately where a value comes from:

| Prefix | What It Points To | Example |
|---|---|---|
| `<RESOURCE_TYPE>.<NAME>.<ATTR>` | Exported attribute of a managed resource | `aws_instance.web.public_ip` |
| `data.<TYPE>.<NAME>.<ATTR>` | Attribute read by a data source | `data.aws_ami.ubuntu.id` |
| `var.<NAME>` | Input variable value | `var.instance_count` |
| `local.<NAME>` | Local computed value (`locals {}`) | `local.common_tags` |
| `module.<NAME>.<OUTPUT>` | Output exported by a child module | `module.vpc.vpc_id` |
| `path.module` / `path.root` / `path.cwd` | Filesystem directory paths | `${path.module}/files` |
| `terraform.workspace` | Active CLI workspace name | `terraform.workspace` |
| `count.index` | Zero-based index inside a `count` block (`0`, `1`, `2`...) | `count.index` |
| `each.key` / `each.value` | Current key and value inside a `for_each` block | `each.key`, `each.value` |

### 4b.3: Resource Addresses and Splat Expressions (`[*]`)

Think of a **resource address** as the exact postal address Terraform uses in state and CLI commands (`terraform state show`, `terraform apply -replace=...`) to point to one specific object:

```text
[module.MODULE_NAME[INDEX].]RESOURCE_TYPE.RESOURCE_NAME[INSTANCE_INDEX]
```

- `aws_instance.web` (single resource)
- `aws_instance.web[0]` (first instance created with `count = 3`)
- `aws_instance.web["api"]` (instance keyed `"api"` created with `for_each`)
- `module.vpc.aws_subnet.private[1]` (indexed resource inside a child module)

When a resource uses `count = 3`, you get a list of three objects. To grab one attribute from *every* instance cleanly as a list, use the **splat expression** `[*]`:

```hcl
output "all_ips" {
  value = aws_instance.web[*].public_ip
}
```

If the resource uses `for_each` instead of `count`, it produces a map (key-value pairs) rather than a list, so `[*]` cannot index it directly. Convert the map's values to a list first with `values()`:

```hcl
output "all_ips" {
  value = values(aws_instance.web)[*].public_ip
}
```

### 4b.4: Hands-On Lab: Cross-Resource References and the Dependency Graph

- **Directory:** [examples/04b-references-deps/](./examples/04b-references-deps/main.tf)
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

resource "random_pet" "prefix" {
  length = 2
}

resource "local_file" "config" {
  filename = "${path.module}/${random_pet.prefix.id}.cfg"
  content  = "setting=value"
}

resource "local_file" "readme" {
  filename = "${path.module}/README.txt"
  content  = "Configuration file: ${local_file.config.filename}"
}

resource "local_file" "metadata" {
  filename   = "${path.module}/metadata.json"
  content    = jsonencode({ created_by = "Terraform" })
  depends_on = [local_file.readme]
}
```

Run `cd examples/04b-references-deps && terraform init && terraform apply`, then inspect `terraform graph` and `terraform.tfstate` to see how `prefix -> config -> readme -> metadata` forms an ordered chain (the first two links implicit, the final link explicit via `depends_on`). Clean up with `terraform destroy`.

### 4b.5: Mini-Quiz: References and Splat Expressions

*Original certification-style practice questions.*

**O4-MQ04** `[true-false]`
A resource's local name declared inside a child module can be referenced directly from a sibling module without using outputs.
- A. True
- B. False

**O4-MQ05** `[single | code]`
Given `resource "aws_instance" "web" { count = 2 }`, which expression returns a list of both instance IDs?
- A. `aws_instance.web.id`
- B. `aws_instance.web[*].id`
- C. `aws_instance.web[0].id`
- D. `aws_instance.web[].id`

**O4-MQ06** `[multi(2) | code]`
Which two configuration lines create a dependency on another resource? (**Select TWO**)
- A. `ami = var.ami_id`
- B. `subnet_id = aws_subnet.main.id`
- C. `depends_on = [aws_vpc.main]`
- D. `tags = { Name = "web" }`

<details>
<summary>Show answers</summary>

- **O4-MQ04: B (False)**
  - **Why it's correct:** Local names only exist inside the module where they are written. To share a value with another module, export it through an `output` block and pass it via the parent module.
  - **Why A is wrong:** Modules are isolated namespaces by design.
- **O4-MQ05: B**
  - **Why it's correct:** The splat operator `[*]` extracts the `.id` attribute from every element in the `count` list and returns a list of both IDs.
  - **Why the others are wrong:** **A.** Fails when `count` is set because `web` is a list, not a single instance. **C.** Returns only the first instance's ID as a single string. **D.** `[]` without `*` is invalid syntax.
- **O4-MQ06: B, C**
  - **Why it's correct:** Referencing `aws_subnet.main.id` creates an implicit dependency (B), and `depends_on = [aws_vpc.main]` creates an explicit dependency (C).
  - **Why the others are wrong:** **A & D.** Input variables and static string tags do not reference other resources.

</details>

---

## Objective 4c: Use variables and outputs

*Sources: [Input Variables (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/variables), [Local Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/locals), [Output Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/outputs)*

### 4c.1: Input Variables (`variable` Block) and Precedence

**Scenario:** You want to deploy the exact same application code to `dev` (small `t3.micro` server) and `prod` (larger `t3.large` server). If you hardcode `"t3.micro"` inside `main.tf`, you end up duplicating files for every environment. **Input variables** act like function parameters so you can reuse one codebase with different values per environment.

```hcl
variable "instance_type" {
  type        = string
  description = "EC2 virtual machine size"
  default     = "t3.micro"
  sensitive   = false
  nullable    = false # Terraform 1.1+: rejects null values

  validation {
    condition     = can(regex("^t3\\.", var.instance_type))
    error_message = "Instance type must belong to the t3 family."
  }
}
```

- **Required vs. optional:** If you omit `default`, the variable is **required**. If no value is supplied, Terraform prompts interactively (or errors in CI when `-input=false`).
- **`sensitive = true`:** Redacts the value from terminal output (`plan`/`apply`), **not** from `terraform.tfstate`.
- **`ephemeral = true` (1.10+):** Keeps temporary secrets out of both state and plan files (covered in full in Part 2 §4h).

**Variable Precedence (highest to lowest):**

When the same variable is set in more than one place, the higher source wins:

1. Command-line `-var` or `-var-file` flags (if passed multiple times, the **last** one on the command line wins)
2. `*.auto.tfvars` and `*.auto.tfvars.json` files (loaded automatically in alphabetical order)
3. `terraform.tfvars.json` (loaded automatically if present)
4. `terraform.tfvars` (loaded automatically if present)
5. Environment variables named `TF_VAR_<name>` (for example `export TF_VAR_instance_type=t3.small`)
6. `default` inside the `variable` block

> **Watch out for this exam trap:** Only `terraform.tfvars`, `terraform.tfvars.json`, `*.auto.tfvars`, and `*.auto.tfvars.json` load automatically! A custom file named `prod.tfvars` is **ignored** unless you explicitly pass `-var-file=prod.tfvars`. Never commit `.tfvars` files that contain secrets.

### 4c.2: Local Values (`locals` Block)

Think of **`locals`** as private scratchpad constants inside a module. Unlike input variables, callers cannot override a `local` from outside. They keep messy repeated expressions clean and readable:

```hcl
locals {
  name_prefix = "${var.project}-${terraform.workspace}"
  common_tags = {
    Project   = var.project
    ManagedBy = "Terraform"
  }
}
```

One local value can reference another local value declared earlier or later in the same block, as long as they do not form a circular loop.

### 4c.3: Output Values (`output` Block)

**Outputs** are Terraform's return values. They serve three purposes:

1. **Root module display:** Printed at the end of `terraform apply` and queryable anytime with `terraform output` or `terraform output <NAME>`.
2. **Child-to-parent wiring:** Expose values from a child module so the parent can read them via `module.<NAME>.<OUTPUT>`. (Child module outputs do **not** print to the CLI unless the root module re-exports them.)
3. **Cross-stack sharing:** Stored in state so another configuration can read them with `data "terraform_remote_state"` (Objective 6).

> **Security check:** Marking an output `sensitive = true` hides it from `terraform apply` and plain `terraform output`, but `terraform output -json` and `terraform output <NAME>` still reveal it, and the value is still stored in plain text inside `terraform.tfstate`!

### 4c.4: Hands-On Lab: Variables, Precedence, and Sensitive Outputs

- **Directory:** [examples/04c-variables-outputs/](./examples/04c-variables-outputs/main.tf) (`variables.tf` + `main.tf`)
- **Validation status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`

```hcl
# variables.tf
variable "file_name" {
  type        = string
  description = "Name of the local file to create"
  default     = "default.txt"
}

variable "file_content" {
  type        = string
  description = "Content to write into the file (marked sensitive in CLI output)"
  default     = "DemoSecretValue"
  sensitive   = true
}

variable "append_header" {
  type        = bool
  description = "Whether to prepend a standard header line"
  default     = false
}
```

**Try it yourself:**

1. `cd examples/04c-variables-outputs && terraform init`
2. Run `terraform apply -var="file_content=Secret123" -var="append_header=true" -auto-approve`. Notice `file_content` displays as `(sensitive value)`.
3. Run `terraform output` (still redacted!), then run `terraform output file_content` and `terraform output -json` to see how `sensitive = true` is CLI redaction only, not encryption.
4. Clean up with `terraform destroy -auto-approve`.

### 4c.5: Mini-Quiz: Variables and Outputs

*Original certification-style practice questions.*

**O4-MQ07** `[true-false]`
If an input variable has no `default` and no value is provided, Terraform automatically assigns `null` and proceeds with the plan.
- A. True
- B. False

**O4-MQ08** `[single]`
Which variable source has the highest precedence when the same variable is set in multiple places?
- A. Environment variable `TF_VAR_name`
- B. `terraform.tfvars`
- C. Command-line `-var 'name=value'`
- D. The `default` argument in the `variable` block

**O4-MQ09** `[multi(2)]`
Which two statements about output values are true? (**Select TWO**)
- A. Outputs from child modules are automatically printed to the CLI after `terraform apply`.
- B. Outputs marked `sensitive = true` are encrypted inside `terraform.tfstate`.
- C. Individual root outputs can be queried with `terraform output NAME`.
- D. Root outputs are stored in state and can be shared across configurations via `terraform_remote_state`.

<details>
<summary>Show answers</summary>

- **O4-MQ07: B (False)**
  - **Why it's correct:** A variable without a `default` is required. If you do not supply a value, Terraform prompts you interactively (or fails in non-interactive CI mode) instead of silently continuing with `null`.
  - **Why A is wrong:** You only get `null` if you explicitly set `default = null` or pass `null` as the value.
- **O4-MQ08: C**
  - **Why it's correct:** Command-line `-var` and `-var-file` flags sit at the very top of Terraform's variable precedence ladder and override `.tfvars` files, `TF_VAR_*` environment variables, and defaults.
  - **Why the others are wrong:** **A, B, D.** All three sit lower in precedence than `-var`.
- **O4-MQ09: C, D**
  - **Why it's correct:** `terraform output NAME` fetches a single root output (C), and root outputs live in state where another workspace can read them via `terraform_remote_state` (D).
  - **Why the others are wrong:** **A.** Child module outputs only appear on the CLI if the root module re-exports them. **B.** `sensitive = true` hides CLI output only; it never encrypts state.

</details>

---

## Objective 4d: Understand and use complex types

*Sources: [Type Constraints (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/type-constraints), [Customize Terraform Configuration with Variables](https://developer.hashicorp.com/terraform/tutorials/configuration-language/variables)*

### 4d.1: Primitive, Collection, and Structural Types

Suppose you are writing a module that creates a fleet of servers. A single `string` is not enough when each server needs a name, a size, a list of open ports, and a map of tags. That is where Terraform's type system saves you from passing the wrong shape of data.

1. **Primitive types (single values):**
   - `string`: Text (`"hello"`)
   - `number`: Integer or decimal (`42`, `3.14`)
   - `bool`: `true` or `false`
   - *Type conversion:* Terraform automatically converts compatible primitives when needed, such as `"443"` into `443` for a `number` or `list(number)`.

2. **Collection types (many elements, ALL sharing ONE element type):**
   - `list(T)`: Ordered sequence where duplicates are allowed (`list(string)` -> `["a", "b", "a"]`). Indexed by number (`[0]`).
   - `set(T)`: Unordered collection of **unique** values (`set(string)` -> duplicates removed, no guaranteed order, cannot index with `[0]`).
   - `map(T)`: Key-value lookup table where keys are strings and all values share type `T` (`map(string)` -> `{ env = "prod", team = "core" }`).

3. **Structural types (fixed fields that CAN mix different types):**
   - `object({ ... })`: Named attributes with specific types per key (great for structured configs!).
   - `tuple([ ... ])`: Fixed-length ordered sequence with a specific type at each position.

```hcl
variable "server" {
  type = object({
    name    = string
    cpu     = number
    enabled = optional(bool, true)     # Terraform 1.3+: optional with default!
    tags    = optional(map(string), {})
  })
}

variable "endpoint" {
  type = tuple([string, number]) # Example: ["example.com", 443]
}
```

### 4d.2: How `any` Actually Works (Common Exam Misconception)

Many beginners think `map(any)` means "a single map can hold a string, a number, and a nested list all at once." Not quite!

`any` is a **type placeholder** telling Terraform: *"Wait until the caller passes a map, figure out ONE common type that fits all the values inside that map, and convert them to it."*

- `{ a = "one", b = 2 }` works for `map(any)` because Terraform automatically converts `2` into `"2"`, producing a uniform `map(string)`.
- `{ a = "one", b = [1, 2] }` **fails** for `map(any)` because a string and a list cannot be converted to a single common type! If you genuinely need mixed attribute types in one structure, use `object({...})`.

### 4d.3: Hands-On Lab: Complex Types and Optional Attributes

- **Directory:** [examples/04d-complex-types/](./examples/04d-complex-types/main.tf) (`variables.tf` + `main.tf`)
- **Validation status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`

```hcl
# variables.tf
variable "servers" {
  type = list(object({
    name = string
    size = string
    tags = optional(map(string), {})
  }))
  default = [
    { name = "web", size = "small" },
    { name = "db", size = "large", tags = { backup = "true" } }
  ]
}

variable "regions" {
  type    = set(string)
  default = ["us-east-1", "us-west-2"]
}
```

Notice the first server (`web`) omits `tags` completely and automatically receives `{}` thanks to `optional(map(string), {})` (Terraform 1.3+). Run `cd examples/04d-complex-types && terraform init && terraform apply`, inspect `servers.txt`, then clean up with `terraform destroy`.

### 4d.4: Mini-Quiz: Complex Types

*Original certification-style practice questions.*

**O4-MQ10** `[true-false]`
A `tuple` type constraint requires every element to have the exact same data type.
- A. True
- B. False

**O4-MQ11** `[single]`
Which type constraint enforces a key-value map where every value must be a string?
- A. `map`
- B. `map(string)`
- C. `object(string)`
- D. `list(string)`

**O4-MQ12** `[multi(3) | code]`
Given `variable "data" { type = map(any) }`, which three assignments are valid? (**Select THREE**)
- A. `{ a = "one", b = 2 }`
- B. `{ a = "one", b = "two" }`
- C. `["one", "two"]`
- D. `{ nested = { x = 1 } }`

<details>
<summary>Show answers</summary>

- **O4-MQ10: B (False)**
  - **Why it's correct:** A `tuple` is a fixed-length sequence where each position can have a *different* type, such as `tuple([string, number, bool])`. A `list` is the one that requires all elements to share the same type.
  - **Why A is wrong:** Confuses `tuple` (mixed positional types) with `list` (single uniform element type).
- **O4-MQ11: B**
  - **Why it's correct:** `map(string)` enforces a map where every value is a string.
  - **Why the others are wrong:** **A.** Bare `map` is legacy shorthand for `map(any)`, which does not restrict values to strings. **C.** `object()` requires named attributes, not a single type. **D.** `list(string)` is a list, not a map.
- **O4-MQ12: A, B, D**
  - **Why it's correct:** All three are maps whose values can unify to a single element type: `{ a = "one", b = 2 }` converts `2` to `"2"` (`map(string)`, A), `{ a = "one", b = "two" }` is `map(string)` (B), and `{ nested = { x = 1 } }` is a map of objects (D).
  - **Why C is wrong:** `["one", "two"]` is a list/tuple, not a map.

</details>

---

## How HashiCorp Can Test This (Part 1)

1. **`resource` vs. `data` addressing:** Managed resources have NO `resource.` prefix (`aws_instance.web.id`); data sources ALWAYS start with `data.` (`data.aws_ami.ubuntu.id`).
2. **`.tfvars` auto-loading trap:** Only `terraform.tfvars`, `terraform.tfvars.json`, `*.auto.tfvars`, and `*.auto.tfvars.json` load automatically. A file named `dev.tfvars` requires `-var-file=dev.tfvars`.
3. **Variable precedence ladder:** `-var` / `-var-file` (highest) > `*.auto.tfvars` > `terraform.tfvars.json` > `terraform.tfvars` > `TF_VAR_*` > `default` (lowest).
4. **Splat on `count` vs. `for_each`:** `aws_instance.web[*].id` works on `count` (a list). On `for_each` (a map), you must wrap it in `values(aws_instance.web)[*].id` or use a `for` expression.
5. **`list` vs. `set` vs. `tuple` vs. `object`:**
   - Ordered + uniform type = `list(T)`.
   - Unordered + unique + uniform type = `set(T)` (no `[0]` indexing!).
   - Fixed length + mixed types by position = `tuple([...])`.
   - Fixed named keys + mixed types = `object({...})`.
6. **Automatic primitive conversion:** Terraform converts numeric strings like `"443"` into `443` when assigned to `number` or `list(number)`.

---

## Objective 4 Part 1 Quiz

*These are original certification-style practice questions aligned to Terraform 1.12. Record your answers before opening **Show answers**.*

**O4-Q01** `[true-false]`
A `data` block supports the `count` meta-argument to query multiple instances of a data source.
- A. True
- B. False

*Source: [Data Sources (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/data-sources)*

**O4-Q02** `[single | code]`
You need to reference the `private_ip` attribute of a resource declared as `resource "aws_instance" "app" {}`. Which expression is valid?
- A. `aws_instance.app.private_ip`
- B. `resource.aws_instance.app.private_ip`
- C. `data.aws_instance.app.private_ip`
- D. `var.aws_instance.app.private_ip`

*Source: [References to Named Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/references)*

**O4-Q03** `[multi(3)]`
Which three are valid meta-arguments on a `resource` block? (**Select THREE**)
- A. `depends_on`
- B. `sensitive`
- C. `lifecycle`
- D. `provider`
- E. `validation`

*Source: [Resource Meta-Arguments (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/resources/syntax#meta-arguments)*

**O4-Q04** `[true-false]`
A local value inside a `locals` block can reference another local value declared later in the same block, provided there is no circular dependency.
- A. True
- B. False

*Source: [Local Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/locals)*

**O4-Q05** `[single | scenario]`
Given `variable "instance_count" { type = number; default = 1 }`, you export `TF_VAR_instance_count=3` in your shell and run `terraform plan -var="instance_count=5"`. Which value does Terraform use?
- A. `1`
- B. `3`
- C. `5`
- D. Terraform exits with a variable conflict error.

*Source: [Input Variable Precedence (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/variables#variable-definition-precedence)*

**O4-Q06** `[single | code]`
Which type constraint accurately validates `{ id = "i-123", tags = { Name = "web" } }`?
- A. `map(string)`
- B. `object({ id = string, tags = map(string) })`
- C. `list(string)`
- D. `tuple([string, map(string)])`

*Source: [Type Constraints (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/type-constraints)*

**O4-Q07** `[true-false]`
Output values marked `sensitive = true` are automatically encrypted inside `terraform.tfstate`.
- A. True
- B. False

*Source: [Output Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/outputs#sensitive-suppressing-values-in-cli-output)*

**O4-Q08** `[single | code]`
Given `resource "aws_instance" "web" { count = 3 }`, which expression returns a list of all three instance IDs?
- A. `aws_instance.web.id`
- B. `aws_instance.web[*].id`
- C. `aws_instance.web[0].id`
- D. `aws_instance.web[].id`

*Source: [Splat Expressions (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/splat)*

**O4-Q09** `[multi(3)]`
Which three statements about `data` sources are true? (**Select THREE**)
- A. Data sources read existing external infrastructure without managing its lifecycle.
- B. Data sources are read during `terraform plan` when all of their arguments are known.
- C. Data sources modify remote infrastructure during `terraform apply`.
- D. Data sources support the `depends_on` meta-argument.

*Source: [Data Sources (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/data-sources)*

**O4-Q10** `[true-false]`
A root module accesses an output declared in a child module using the syntax `module.MODULE_NAME.OUTPUT_NAME`.
- A. True
- B. False

*Source: [Output Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/outputs)*

**O4-Q11** `[single | scenario]`
You want to restrict an input variable `environment` so it only accepts `"dev"`, `"staging"`, or `"prod"`, failing early during `terraform plan` if another string is supplied. Which configuration feature should you add?
- A. Set `type = string` and wait for the cloud provider API to reject invalid names.
- B. Add a `validation` block inside the `variable` block using `contains(["dev", "staging", "prod"], var.environment)`.
- C. Set `sensitive = true` on the variable block.
- D. Store the allowed names inside an `output` block.

*Source: [Custom Validation Rules (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/variables#custom-validation-rules)*

**O4-Q12** `[single | code]`
Which expression correctly references the `id` attribute of `data "aws_ami" "ubuntu" {}`?
- A. `resource.aws_ami.ubuntu.id`
- B. `data.aws_ami.ubuntu.id`
- C. `aws_ami.ubuntu.data.id`
- D. `var.aws_ami.ubuntu.id`

*Source: [Data Sources (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/data-sources)*

**O4-Q13** `[true-false]`
A `set(string)` type constraint guarantees both element uniqueness and preserved insertion order.
- A. True
- B. False

*Source: [Type Constraints (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/type-constraints)*

**O4-Q14** `[single | code]`
Given `variable "ports" { type = list(number) }`, which assignment fails type validation?
- A. `[80, 443]`
- B. `[80, "443"]`
- C. `[80, "https"]`
- D. `[]`

*Source: [Type Conversion (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/type-constraints#conversion-of-primitive-types)*

**O4-Q15** `[multi(4)]`
Which four methods are valid ways to supply a value to an input variable? (**Select FOUR**)
- A. Setting a `default` inside the `variable` block.
- B. Defining the value in `terraform.tfvars`.
- C. Hardcoding a literal inside a `resource` block instead of referencing `var.*`.
- D. Passing `-var` on the command line.
- E. Exporting an environment variable named `TF_VAR_<name>`.

*Source: [Input Variables (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/variables)*

<details>
<summary>Show answers</summary>

### Objective 4 Part 1 Answer Key

**O4-Q01: A (True)**
- **Why it's correct:** Just like `resource` blocks, `data` blocks support both `count` and `for_each` when you need to look up several existing items.
- **Why B is wrong:** `count` is not limited to managed resources.

**O4-Q02: A**
- **Why it's correct:** Managed resources are referenced as `<RESOURCE_TYPE>.<LOCAL_NAME>.<ATTRIBUTE>`, with no `resource.` prefix.
- **Why the others are wrong:**
  - **B.** Terraform does not use a `resource.` prefix.
  - **C.** `data.` is only for `data` blocks.
  - **D.** `var.` is only for input variables.

**O4-Q03: A, C, D**
- **Why it's correct:** `depends_on` (A), `lifecycle` (C), and `provider` (D) are built-in resource meta-arguments (along with `count` and `for_each`).
- **Why the others are wrong:**
  - **B.** `sensitive` belongs on `variable` and `output` blocks, not on `resource` blocks.
  - **E.** `validation` blocks belong inside `variable` blocks.

**O4-Q04: A (True)**
- **Why it's correct:** Terraform evaluates HCL using a dependency graph rather than top-to-bottom line order, so one local value can freely reference another local defined further down in the file as long as there is no circular loop.
- **Why B is wrong:** Declaration order inside `locals {}` does not restrict references.

**O4-Q05: C**
- **Why it's correct:** Command-line `-var` has the highest variable precedence, so `5` beats both `TF_VAR_instance_count=3` and `default = 1`.
- **Why the others are wrong:**
  - **A & B.** Defaults and `TF_VAR_*` sit lower on the precedence ladder.
  - **D.** Setting a variable in multiple places is normal and resolves cleanly by precedence rather than throwing an error.

**O4-Q06: B**
- **Why it's correct:** The value has two named attributes of *different* types (`id` is a `string`, while `tags` is a `map(string)`), which requires a structural `object({...})` type.
- **Why the others are wrong:**
  - **A.** `map(string)` requires every top-level value to be a string, so `tags` (a map) fails.
  - **C & D.** Both expect square-bracket sequences (`[...]`), not a key-value object (`{...}`).

**O4-Q07: B (False)**
- **Why it's correct:** Marking an output `sensitive = true` only hides it in normal terminal output. Inside `terraform.tfstate`, the value is still written in plain-text JSON.
- **Why A is wrong:** State encryption comes from your remote backend (like S3 SSE or HCP Terraform), not from `sensitive = true`.

**O4-Q08: B**
- **Why it's correct:** The splat operator `[*]` loops over every instance created by `count = 3` and collects all three `.id` values into a single list.
- **Why the others are wrong:**
  - **A.** Fails because `web` is a list of three instances, not a single instance.
  - **C.** Returns only the first instance's ID as one string.
  - **D.** `[]` without `*` is a syntax error.

**O4-Q09: A, B, D**
- **Why it's correct:** Data sources read existing info without managing it (A), evaluate during `plan` whenever inputs are known (B), and accept `depends_on` when a read must wait for another resource (D).
- **Why C is wrong:** Data sources are strictly read-only and never modify remote infrastructure.

**O4-Q10: A (True)**
- **Why it's correct:** `module.<MODULE_NAME>.<OUTPUT_NAME>` is the exact syntax a parent module uses to read a child module's exported output.
- **Why B is wrong:** Direct references to resources inside a child module are not allowed; outputs are the required bridge.

**O4-Q11: B**
- **Why it's correct:** Adding a `validation` block with `contains(["dev", "staging", "prod"], var.environment)` checks the input during `plan` and stops immediately with your custom error message if someone passes `"qa"`.
- **Why the others are wrong:**
  - **A.** Waiting for the cloud API gives late, confusing errors (or worse, succeeds with a typo).
  - **C & D.** `sensitive` only redacts output, and `output` blocks do not validate inputs.

**O4-Q12: B**
- **Why it's correct:** Data source references always begin with `data.`, followed by `<DATA_TYPE>.<LOCAL_NAME>.<ATTRIBUTE>`.
- **Why the others are wrong:**
  - **A, C, D.** None of those follows Terraform's `data.<TYPE>.<NAME>.<ATTR>` syntax.

**O4-Q13: B (False)**
- **Why it's correct:** A `set(string)` guarantees unique elements, but sets are **unordered**. If you need preserved order and numeric indexing (`[0]`), use `list(string)` instead.
- **Why A is wrong:** Sets never promise to keep your original order.

**O4-Q14: C**
- **Why it's correct:** `"https"` cannot be converted into a number, so `[80, "https"]` fails `list(number)` type validation.
- **Why the others are wrong:**
  - **A & D.** Both are clean lists of numbers (an empty list is valid).
  - **B.** Terraform automatically converts numeric strings like `"443"` into the number `443`, so `[80, "443"]` succeeds!

**O4-Q15: A, B, D, E**
- **Why it's correct:** Defaults (A), `terraform.tfvars` (B), CLI `-var` flags (D), and `TF_VAR_*` environment variables (E) are all standard ways to assign input variables.
- **Why C is wrong:** Hardcoding a value inside a resource bypasses the input variable completely.

</details>

---

## Quick Revision Summary (Part 1)

- **`resource` vs. `data` (4a):** `resource` owns full CRUD lifecycle (`TYPE.NAME`); `data` is read-only lookup (`data.TYPE.NAME`).
- **References & splat (4b):** Attribute references create implicit dependencies automatically; use `[*]` on `count` lists and `values(...)[*]` on `for_each` maps.
- **Variables, locals, outputs (4c):** Precedence is `-var`/`-var-file` > `*.auto.tfvars` > `terraform.tfvars.json` > `terraform.tfvars` > `TF_VAR_*` > `default`. Arbitrary `*.tfvars` files do NOT auto-load. `sensitive = true` hides CLI display only (not state).
- **Complex types (4d):** `list` (ordered, single type), `set` (unordered, unique, single type), `map` (string keys, single value type), `object` (named keys, mixed types, supports `optional()` in 1.3+), `tuple` (fixed length, mixed positional types).

---

## Official References

- [Resources (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/resources)
- [Data Sources (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/data-sources)
- [References to Named Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/references)
- [Input Variables (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/variables)
- [Local Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/locals)
- [Output Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/outputs)
- [Type Constraints (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/type-constraints)

---

> **Halfway through Objective 4!** If Terraform configuration were a skyscraper, Part 1 was pouring the concrete foundation and wiring the plumbing. Part 2 is where we add the express elevators, safety checks, and secret vaults.
>
> **Quick score check:** If you scored **below 70%** on the Part 1 quiz (fewer than 11 out of 15), take a short breather and revisit the variable precedence ladder and `list` vs. `set` vs. `object` rules before jumping into Part 2. Type constraints tripped me up plenty of times on my first read, and running the four small labs in `examples/04a-*` to `04d-*` makes them stick fast.

Next up: [Objective 4 (Part 2): Expressions, dependencies, conditions, and sensitive data](./04-Terraform-configuration-part-2.md)
