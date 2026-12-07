[← README](./README.md) | [← Previous: Objective 4 (Part 1)](./04-Terraform-configuration-part-1.md) | [Next, Objective 5: Terraform Modules →](./05-Terraform-modules.md)

# Objective 4 (Part 2): Terraform configuration (Dynamic expressions, Dependencies, Conditions, and Sensitive data)

Welcome to the second half of Objective 4. In [Part 1](./04-Terraform-configuration-part-1.md), you built the foundation: resources, data sources, references, variables, outputs, and complex types. Now you are stepping into the part of Terraform that turns repetitive copy-paste files into smart, resilient, production-ready infrastructure.

Think of Part 1 as learning the nouns of Terraform and Part 2 as learning the verbs, safety rails, and vault doors. Here is what we will cover:

- [Objective 4e: Write dynamic configuration using expressions and functions](#objective-4e-write-dynamic-configuration-using-expressions-and-functions)
- [Objective 4f: Define resource dependencies in configuration](#objective-4f-define-resource-dependencies-in-configuration)
- [Objective 4g: Validate configuration using custom conditions](#objective-4g-validate-configuration-using-custom-conditions)
- [Objective 4h: Understand best practices for managing sensitive data, including secrets management with Vault](#objective-4h-understand-best-practices-for-managing-sensitive-data-including-secrets-management-with-vault)
- [How HashiCorp Can Test This (Part 2)](#how-hashicorp-can-test-this-part-2)
- [Objective 4 Part 2 Quiz: Expressions, Dependencies, Validation, and Secrets](#objective-4-part-2-quiz-expressions-dependencies-validation-and-secrets)
- [Quick Revision Summary](#quick-revision-summary)
- [Official References](#official-references)

> **Why this half matters so much on the 004 exam:** Sub-objectives **4f** (dependencies and lifecycle), **4g** (custom conditions and `check` blocks), and **4h** (sensitive data, ephemeral values, write-only arguments, and Vault) are major focus areas on Terraform Associate (004). Take your time with the runnable labs and comparison tables below.

---

## Objective 4e: Write dynamic configuration using expressions and functions

*Primary sources: [Expressions (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions), [Built-in Functions (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/functions), [Dynamic Blocks (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/dynamic-blocks)*

Imagine you are spinning up infrastructure for a small startup. On day one, you have a single web server and one firewall rule. Copy-pasting a block feels harmless. Six months later, you have twelve microservices, three environments (`dev`, `staging`, `prod`), and twenty firewall ports. Suddenly, copy-paste is a full-time job where one missed line breaks production at 2 a.m.

Expressions, loops, `dynamic` blocks, and built-in functions are how Terraform lets you write clean, reusable logic instead of repeating yourself.

### 4e.1: Expressions Overview

An **expression** is any piece of HCL that computes a value rather than hardcoding it. You will run into eight everyday families of expressions:

- **Literals (simple values):** `"hello"`, `42`, `true`, `null`
- **References:** `var.name`, `local.env`, `aws_instance.web.id`
- **Operators:** arithmetic (`+`, `-`, `*`, `/`, `%`), comparison (`==`, `!=`, `<`, `>`, `<=`, `>=`), and logical (`&&`, `||`, `!`)
- **Conditionals:** `condition ? true_val : false_val`
- **`for` expressions:** `[for s in var.list : upper(s)]`
- **Splat expressions:** `aws_instance.web[*].id`
- **String templates:** `"Hello, ${var.name}!"`
- **Function calls:** `upper("hello")`, `merge(map_a, map_b)`

Two safety helpers belong in every practitioner's pocket:

- **`can(expression)`** tests whether an expression succeeds without throwing a plan-time error, returning `true` or `false`. You will see it constantly inside variable `validation` blocks, such as `can(regex("^v[0-9]+", var.app_version))`.
- **`try(expr1, expr2, fallback)`** evaluates expressions from left to right and returns the first one that succeeds without an error. It is great for reading optional nested map keys safely.

> **Readability rule of thumb:** If an inline expression inside a `resource` block makes you squint, pull it out into a `locals {}` block with a clear name. Future-you (and your teammates reviewing pull requests) will be grateful.

### 4e.2: Conditional Expressions

A conditional expression acts like a compact if/else switch:

```hcl
condition ? value_if_true : value_if_false
```

For example, picking a bigger server in production while keeping development cheap:

```hcl
resource "aws_instance" "web" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.environment == "prod" ? "t3.large" : "t3.micro"
}
```

Keep three rules in mind:

1. The `condition` must evaluate to a boolean (`true` or `false`).
2. Both result branches must have the **same type** (or types Terraform can safely unify, such as converting a number and a numeric string, though matching types explicitly is cleaner).
3. You can nest conditionals, but nested ternary chains quickly become unreadable. Use a lookup map in `locals` when you have three or more environments:

```hcl
locals {
  instance_sizes = {
    dev     = "t3.micro"
    staging = "t3.small"
    prod    = "t3.large"
  }
  chosen_size = lookup(local.instance_sizes, var.environment, "t3.micro")
}
```

### 4e.3: `count` vs `for_each`

Before jumping into `for` expressions and `dynamic` blocks, you need a crystal-clear picture of Terraform's two resource-level looping meta-arguments: **`count`** and **`for_each`**. Both let one `resource` (or `module`) block create multiple instances, and both are favourite exam targets.

Imagine you are managing three database users: `["alice", "bob", "carol"]`.

- With **`count = length(var.users)`**, Terraform tracks those resources by **numeric list index**: `[0]` is Alice, `[1]` is Bob, `[2]` is Carol. Now suppose Alice leaves the company and you remove `"alice"` from the list. Bob shifts from index `1` to `0`, and Carol shifts from index `2` to `1`. Terraform sees different names at `[0]` and `[1]`, so it **modifies or destroys and recreates Bob and Carol** even though only Alice left!
- With **`for_each = toset(var.users)`**, Terraform tracks those resources by **stable string key**: `["alice"]`, `["bob"]`, `["carol"]`. When you remove `"alice"`, Terraform destroys `["alice"]` and leaves Bob and Carol completely untouched.

| Dimension | `count` | `for_each` |
|---|---|---|
| **Accepted input type** | Whole number (`0`, `1`, `2`, ...) | `map` or `set(string)` (use `toset()` on a list) |
| **Instance address format** | Numeric index: `aws_instance.web[0]` | String key: `aws_instance.web["web-a"]` |
| **Loop helper object** | `count.index` (zero-based integer) | `each.key` and `each.value` (for a set, both equal the element) |
| **Removing an item from the middle** | Shifts later indices; can trigger unwanted updates or replacements | Only destroys the removed key; other instances stay untouched |
| **Best use case** | Identical copies (for example, 3 stateless servers) or an on/off toggle (`count = var.create ? 1 : 0`) | Named resources whose individual identities matter (users, subnets, DNS records, buckets) |
| **Can combine both in one block?** | No, `count` and `for_each` are mutually exclusive in the same block | No, `count` and `for_each` are mutually exclusive in the same block |
| **Plan-time constraint** | Value must be known at plan time (cannot depend on unknown resource attributes) | Map keys or set values must be known at plan time (map values may be unknown until apply) |

```hcl
# Toggle pattern with count (0 or 1 instance)
resource "aws_s3_bucket" "audit_logs" {
  count  = var.enable_audit_logs ? 1 : 0
  bucket = "acme-audit-logs"
}

# Stable key pattern with for_each
resource "aws_s3_bucket" "team_buckets" {
  for_each = toset(["analytics", "billing", "media"])
  bucket   = "acme-${each.key}"
}
```

### 4e.4: `for` Expressions and Splat Expressions

Whereas `count` and `for_each` multiply entire resource blocks, **`for` expressions** transform one collection (list, set, tuple, map, or object) into a new collection. Think of them as a conveyor belt: items go in, get transformed or filtered, and come out as a new list or map.

The outer brackets decide the output type: `[ ... ]` builds a tuple/list, while `{ ... }` builds an object/map.

```hcl
# 1. List transformation (square brackets)
[for s in var.names : upper(s)]
# Input: ["alice", "bob"] -> Output: ["ALICE", "BOB"]

# 2. Map transformation (curly braces with key => value)
{ for k, v in var.tags : k => upper(v) }
# Input: { env = "dev" } -> Output: { env = "DEV" }

# 3. Filtering with an if clause (Terraform has no filter() function)
[for s in var.names : upper(s) if length(s) > 3]

# 4. Grouping duplicate keys into lists using ... (ellipsis)
{ for s in var.servers : s.size => s.name... }
# Groups server names by their size tier: { small = ["web"], large = ["db"] }
```

**Splat expressions (`[*]`)** are a concise shortcut for pulling one attribute out of every element in a list of objects (such as resources created with `count`):

```hcl
resource "aws_instance" "web" {
  count = 3
  # ...
}

output "instance_ids" {
  value = aws_instance.web[*].id
}
```

What if the resource used `for_each` instead of `count`? A `for_each` resource produces a **map**, not a list, so `aws_instance.web[*].id` will not work directly. Wrap it with `values()` first (or use a `for` expression):

```hcl
output "instance_ids" {
  value = values(aws_instance.web)[*].id
}
```

> **Exam note:** You may still see the legacy attribute-only splat `aws_instance.web.*.id` in older configs. Prefer the modern generalized splat `aws_instance.web[*].id`.

### 4e.5: `dynamic` Blocks

Here is a problem every Terraform engineer hits sooner or later: `count` and `for_each` let you repeat an entire top-level `resource` block, **but what if you need to repeat a nested block inside a single resource?**

Classic example: an AWS security group has one top-level `resource "aws_security_group"` block, and inside it you need anywhere from one to ten nested `ingress {}` blocks depending on a list of allowed ports.

That is what a **`dynamic` block** does. It loops over a collection (`for_each`) and generates repeatable nested configuration blocks inside a `resource`, `data`, `provider`, or `provisioner` block.

```hcl
variable "ingress_ports" {
  type    = list(number)
  default = [80, 443, 8080]
}

resource "aws_security_group" "web" {
  name = "web-sg"

  dynamic "ingress" {
    for_each = var.ingress_ports
    content {
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }
}
```

Look closely at the three moving parts:

1. **Label (`"ingress"`):** The exact name of the nested block you want to generate.
2. **`for_each`:** The collection to iterate over (list, set, or map).
3. **`content {}`:** The body of each generated nested block. Inside `content`, the iterator defaults to the dynamic block's label (`ingress.key` and `ingress.value`). You can rename it with `iterator = port` if you prefer `port.value`.

> **When NOT to use `dynamic` blocks:** HashiCorp explicitly recommends using `dynamic` blocks sparingly. Overusing them makes configurations hard to read and maintain. Only use `dynamic` when you are building a reusable module or genuinely need a variable number of nested blocks driven by input data. Also remember: `dynamic` can only generate **nested blocks**; it cannot generate meta-arguments like `lifecycle` or top-level `resource` blocks.

### 4e.6: String Templates and Heredocs

Terraform gives you three tools for building strings cleanly:

- **Interpolation (`${...}`):** Embeds any expression inside a double-quoted string or heredoc:
  ```hcl
  "Hello, ${var.name}!"
  ```
- **Template directives (`%{ ... }`):** Embeds conditional (`if`/`else`/`endif`) or loop (`for`/`endfor`) logic inside a string or template file. Supported since Terraform 0.12. Adding a tilde (`~`) trims surrounding whitespace so your output stays neat:
  ```hcl
  "%{ if var.environment == "prod" }PRODUCTION%{ else }NON-PROD%{ endif }"
  ```
- **Heredoc strings (`<<EOT` and `<<-EOT`):** Writes multi-line strings cleanly. The indented form `<<-EOT` strips common leading whitespace so you can indent the heredoc nicely inside your HCL block:
  ```hcl
  locals {
    banner = <<-EOT
      Welcome to ${var.environment}
      Managed by Terraform
    EOT
  }
  ```

### 4e.7: Built-in Functions and `templatefile()`

Terraform ships with dozens of built-in functions. **You cannot define custom user-written HCL functions**, so knowing the core built-in families (and using `terraform console` to test them) is essential.

- **Numeric:** `max(1, 5, 3)` -> `5`, `min(...)`, `ceil(3.14)` -> `4`, `floor(3.14)` -> `3`
- **String:** `upper("hi")` -> `"HI"`, `lower("HI")` -> `"hi"`, `join(", ", ["a", "b"])` -> `"a, b"`, `split(",", "a,b")` -> `["a", "b"]`, `replace("hello world", "world", "Terraform")`, `substr("hello", 1, 3)` -> `"ell"`, `trimspace(" hi ")` -> `"hi"`, `regex("^[a-z]+", "abc123")` -> `"abc"`, `startswith(...)`, `endswith(...)`
- **Collection:** `length(list)`, `lookup(map, key, default)`, `merge(map1, map2)`, `concat(list1, list2)`, `element(list, index)`, `slice(list, start, end)`, `keys(map)`, `values(map)`, `contains(list, val)`, `flatten(lists)`, `setintersection(s1, s2)`, `setunion(s1, s2)`, `toset(list)`
- **Filesystem:** `file(path)` (reads raw string), `fileexists(path)`, `filebase64(path)`, `templatefile(path, vars_map)`
- **Encoding:** `jsonencode(val)`, `jsondecode(str)`, `yamlencode(val)`, `yamldecode(str)`, `base64encode(str)`, `base64decode(str)`
- **Date and Time:** `timestamp()` (current UTC time, evaluates during apply so avoid putting it directly in managed resource arguments unless you want every plan to show a diff), `formatdate("YYYY-MM-DD", timestamp())`, `timeadd(timestamp(), "24h")`
- **IP and CIDR:** `cidrsubnet("10.0.0.0/16", 8, 2)` -> `"10.0.2.0/24"` (CIDR, or Classless Inter-Domain Routing, is how IP address ranges are sliced into smaller subnets; here Terraform adds 8 prefix bits to turn `/16` into `/24` and picks subnet number `2`), `cidrhost("10.0.0.0/24", 5)` -> `"10.0.0.5"`, `cidrnetmask("10.0.0.0/24")` -> `"255.255.255.0"`
- **Type Conversion:** `tostring()`, `tonumber()`, `tobool()`, `tolist()`, `toset()`, `tomap()`

> **Watch out for `lookup()`:** Always pass all three arguments: `lookup(map, key, default)`. Omitting the default argument has been deprecated since Terraform 0.7 because two-argument lookup is identical to `map[key]`. Use `map[key]` when the key must exist, or `lookup(map, key, default)` when you want a safe fallback.

#### Spotlight on `templatefile(path, vars)`

`templatefile()` is one of the highest-frequency function questions on the exam. It reads a file from disk (any extension works; `.tpl` or `.tftpl` are simply conventions) and renders it using a **map of template variables**:

```hcl
resource "aws_instance" "web" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"

  user_data = templatefile("${path.module}/user_data.tftpl", {
    server_name = var.name
    environment = var.env
  })
}
```

Key exam points:
- First argument: path to the template file (usually anchored with `${path.module}/...`).
- Second argument: a **map** of variable names to values (the template cannot reach out to `var.*` or `local.*` directly; only the keys you pass in the map are available inside the template).
- Return value: a single rendered `string`.

#### Provider-Defined Functions (Terraform 1.8+)

While you still cannot write your own HCL functions, providers can expose custom functions starting in **Terraform 1.8**, called with the `provider::<provider_name>::<function_name>()` syntax:

```hcl
locals {
  parsed_arn = provider::aws::arn_parse("arn:aws:s3:::mybucket")
}
```

For the 004 exam, recognize the `provider::<name>::<fn>()` syntax and know that functions can come from either Terraform Core (built-in) or installed providers.

### 4e.8: Hands-On Lab: Expressions, `for_each`, and `templatefile()`

**Runnable example:** [`examples/04e-expressions-functions/`](./examples/04e-expressions-functions/) (`✅ validated (fmt+validate, Terraform 1.15.8)`, `▶️ executed locally (Terraform 1.15.8)`, zero cloud credentials needed).

This lab uses [`variables.tf`](./examples/04e-expressions-functions/variables.tf), [`template.tpl`](./examples/04e-expressions-functions/template.tpl), and [`main.tf`](./examples/04e-expressions-functions/main.tf) to run conditionals, `for` expressions, `merge()`, `for_each`, splat with `values()`, and `templatefile()` locally.

**Steps:**

1. Change into the example directory and initialize:
   ```bash
   cd examples/04e-expressions-functions
   terraform init
   ```
2. Preview the computed values and generated files:
   ```bash
   terraform plan
   ```
   Notice that `local_file.server_card` creates three distinct instances keyed by stable names (`["web"]`, `["db"]`, `["cache"]`), and `local_file.report` shows the rendered output of `template.tpl`.
3. Apply the configuration and inspect `report.txt`:
   ```bash
   terraform apply -auto-approve
   cat report.txt
   ```
4. Test production mode without editing any file:
   ```bash
   terraform plan -var="environment=prod"
   ```
   Watch how `tier` flips from `"sandbox"` to `"production-grade"` in both `report.txt` and `merged_tags`.
5. Launch `terraform console` to experiment with built-in functions interactively against your live state:
   ```bash
   terraform console
   > upper("terraform")
   "TERRAFORM"
   > lookup(local.all_tags, "owner", "platform-team")
   "platform-team"
   > cidrsubnet("10.0.0.0/16", 8, 2)
   "10.0.2.0/24"
   > exit
   ```
6. Clean up when finished:
   ```bash
   terraform destroy -auto-approve
   ```

### 4e.9: Mini-Quiz: Dynamic Expressions and Functions

#### Question O4-MQ13 (`4e` | `true-false`)
True or False: The `templatefile()` function only works with files that use the `.tpl` filename extension.

#### Question O4-MQ14 (`4e` | `single`)
Which built-in Terraform function combines two maps into a single map?
- A. `concat()`
- B. `join()`
- C. `merge()`
- D. `setunion()`

#### Question O4-MQ15 (`4e` | `multi(2)`)
Which TWO of the following are syntactically valid Terraform expressions? (Select TWO)
- A. `"Hello, ${var.name}"`
- B. `[for x in var.numbers : x if x > 0]`
- C. `if var.env == "prod" then "large" else "small"`
- D. `var.count++`

<details>
<summary>Show Answers (4e Mini-Quiz)</summary>

- **O4-MQ13: False**
  - **Explanation:** `templatefile()` does not care what filename extension you pick. People commonly name templates `.tpl` or `.tftpl` so teammates recognize them at a glance, but `.sh`, `.json`, `.yaml`, or `.txt` all work the exact same way.
  - **Source:** [templatefile Function (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/functions/templatefile)

- **O4-MQ14: C (`merge()`)**
  - **Explanation:** `merge()` combines one or more maps into a single map (if two maps share a key, the later map wins). `concat()` joins lists together, `join()` glues a list of strings together with a separator, and `setunion()` merges sets rather than maps.
  - **Source:** [merge Function (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/functions/merge)

- **O4-MQ15: A, B**
  - **Explanation:** **A** is standard string interpolation, and **B** is a valid `for` expression with an `if` filter. **C** is invalid because HCL uses the ternary operator (`var.env == "prod" ? "large" : "small"`), not `if ... then ... else`. **D** is invalid because Terraform has no `++` increment operator.
  - **Source:** [Expressions (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions)

</details>

---

## Objective 4f: Define resource dependencies in configuration

*Primary sources: [Resource Dependencies (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/depends_on), [The `lifecycle` Meta-Argument (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/lifecycle), [Resource Graph (v1.12.x)](https://developer.hashicorp.com/terraform/internals/v1.12.x/graph)*

Imagine building a house. You cannot put the roof on before pouring the foundation, and you cannot paint a wall before building the wall. On the other hand, once the walls are up, the electrician and the plumber can work in different rooms at the same time.

Terraform thinks about your cloud infrastructure the exact same way. Before creating or destroying anything, it builds a **Directed Acyclic Graph (DAG)** of every resource, data source, module, and provider in your configuration. Nodes are objects, edges are dependencies, and Terraform walks the graph in parallel wherever objects do not depend on one another. When you run `terraform destroy`, Terraform walks that graph in **reverse** so dependent resources are torn down before the resources they rely on.

### 4f.1: Implicit Dependencies vs Explicit `depends_on`

Terraform learns about dependencies in two ways:

1. **Implicit dependencies (preferred):** Whenever Resource B references an attribute of Resource A (such as `vpc_id = aws_vpc.main.id`), Terraform automatically draws a dependency arrow from B to A. You do not need to write any extra wiring, and Terraform knows the exact attribute relationship.
2. **Explicit dependencies (`depends_on`):** Sometimes a hidden dependency exists outside HCL attributes. Classic real-world example: an EC2 virtual server boots with an IAM role (an AWS identity that grants permissions to services) that needs a newly attached `aws_iam_role_policy` to pull files from an S3 storage bucket at startup. The instance references the role, not the policy attachment, so Terraform might launch the instance a second before the policy finishes attaching. Adding `depends_on = [aws_iam_role_policy.app_s3]` tells Terraform: "Wait until that policy is completely applied before starting this instance."

| Dimension | Implicit Dependency | Explicit `depends_on` |
|---|---|---|
| **How it is defined** | Automatic when one block references another block's attribute (`aws_vpc.main.id`) | Manual meta-argument list (`depends_on = [aws_iam_role_policy.app]`) |
| **Granularity** | Specific attribute relationship | Whole resource, data source, or entire module |
| **Impact on parallelism** | Optimal; Terraform only waits where genuinely required | Reduces concurrency; overusing it slows plans and applies |
| **Impact on `data` sources** | Data source reads during plan if inputs are known | Forces a `data` source read to defer until `apply` if the target has pending changes |
| **Triggers replacement on upstream change?** | Only if the referenced attribute changes and the provider marks that argument `ForceNew` | **No.** `depends_on` controls **ordering**, NOT replacement (use `replace_triggered_by` for forced replacement) |
| **Where supported** | Any expression referencing another object | `resource`, `data`, and `module` blocks |
| **Best practice** | Default choice whenever an attribute reference makes sense | Use only for hidden side-effect dependencies, and leave a short comment explaining why |

**Module-level `depends_on`:** You can place `depends_on = [module.network]` on a `module` block so every resource inside the calling module waits for the entire upstream module to finish. Just remember that module-level `depends_on` is a broad brush: it forces Terraform to be conservative with planning and can defer downstream data sources to apply time. Passing a specific module `output` into the next module is usually cleaner and faster.

### 4f.2: The `lifecycle` Meta-Argument

By default, when Terraform needs to replace a resource (for example, changing an immutable argument like an AWS subnet CIDR block), it destroys the old object first and then creates the new one. The `lifecycle` block inside a `resource` lets you change those default rules for safety, zero-downtime swaps, drift tolerance, and coordinated replacements.

```hcl
resource "aws_instance" "web" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"

  lifecycle {
    create_before_destroy = true
    prevent_destroy       = false
    ignore_changes        = [tags, user_data]
    replace_triggered_by  = [aws_security_group.app.id]
  }
}
```

Let's unpack each of the four core `lifecycle` rules (note that `precondition` and `postcondition` also live inside `lifecycle`, and we will cover them in depth in Objective 4g):

1. **`create_before_destroy` (`bool`, default `false`):**
   - **What it does:** Flips the replacement order so Terraform creates the replacement resource **first**, and only destroys the old one after the new one succeeds.
   - **Real-world scenario:** Replacing a launch template, TLS certificate, or web server behind a load balancer without causing an outage.
   - **Important trade-off:** Two instances exist briefly at the same time (small temporary cost), and it fails if the resource enforces a globally or locally unique fixed name (for example, an S3 bucket with a hardcoded `bucket = "my-fixed-name"` or a `local_file` writing to the exact same path). Use `name_prefix` or generated names when enabling `create_before_destroy`.
   - **Propagation nuance:** If Resource A has `create_before_destroy = true`, Terraform automatically propagates that behaviour to resources that Resource A depends on, preventing an impossible ordering loop.

2. **`prevent_destroy` (`bool`, default `false`):**
   - **What it does:** Acts as a big red safety lock. If any plan (including `terraform destroy` or a forced replacement) would destroy this resource, Terraform aborts with an error.
   - **Real-world scenario:** Protecting a production RDS database, KMS key, or state bucket from an accidental keystroke.
   - **Important caveat:** `prevent_destroy` only lives in your `.tf` configuration! If someone deletes the entire `resource` block from the `.tf` file, the safety lock disappears with it, and Terraform will plan to destroy the resource.

3. **`ignore_changes` (list of attributes or keyword `all`):**
   - **What it does:** Tells Terraform to ignore drift on specific attributes after creation (for example, `ignore_changes = [tags, desired_capacity]`, or `ignore_changes = all`).
   - **Real-world scenario:** An Auto Scaling Group whose `desired_capacity` is constantly adjusted by CloudWatch alarms, or tags injected automatically by a corporate governance bot. Without `ignore_changes`, every `terraform apply` would fight the autoscaler and reset capacity back to the hardcoded value.

4. **`replace_triggered_by` (list of references, Terraform 1.2+):**
   - **What it does:** Forces Terraform to replace this resource whenever any referenced **managed resource** (or a specific attribute on a managed resource) is replaced or changed.
   - **Real-world scenario:** You update a configuration trigger (`terraform_data`) or replace a backing security/network resource, and you want an application instance to be cleanly rebuilt even though none of the instance's own direct arguments changed.
   - **High-frequency exam trap:** `replace_triggered_by` accepts **managed resources, resource instances, and managed resource attributes ONLY**. It **cannot** reference `data` sources, `variable`s, or `local`s directly! (If you need to trigger replacement from a variable or local, wrap it in the built-in `terraform_data` resource first, which is why Terraform 1.4 introduced `terraform_data`.)

### 4f.3: Hands-On Lab: Dependencies and `lifecycle` Rules

**Runnable example:** [`examples/04f-dependencies-lifecycle/`](./examples/04f-dependencies-lifecycle/) (`✅ validated (fmt+validate, Terraform 1.15.8)`, `▶️ executed locally (Terraform 1.15.8)`).

Look at [`main.tf`](./examples/04f-dependencies-lifecycle/main.tf): it combines `create_before_destroy`, explicit `depends_on`, implicit references, `ignore_changes`, and `replace_triggered_by` (powered by `terraform_data`) in one tiny local lab.

**Steps:**

1. Initialize and apply:
   ```bash
   cd examples/04f-dependencies-lifecycle
   terraform init
   terraform apply -auto-approve
   ```
   Watch the creation log: `random_pet.first` completes before `random_pet.second` starts (explicit `depends_on`), and `local_file.config` runs after both pets finish (implicit references).
2. Test **`ignore_changes`**: edit `config.txt` or change the `content` string slightly in `main.tf` and run `terraform plan`. Because `ignore_changes = [content]` is set, Terraform ignores content changes in config (note: if you edit `config.txt` directly on disk, `hashicorp/local` still checks file existence/hash on refresh; changing the `content` expression in `main.tf` proves `ignore_changes` cleanly!).
3. Test the **`depends_on` myth**: change `random_pet.first` from `length = 1` to `length = 2` and run `terraform plan`.
   - `random_pet.first` is planned for replacement (`-/+`).
   - `random_pet.second` is **NOT** replaced! That proves `depends_on` controls creation/destruction **ordering**, not replacement propagation.
   - `local_file.config` is also NOT updated because of `ignore_changes = [content]`.
4. Test **`replace_triggered_by`**: change `terraform_data.release_trigger` from `input = "v1"` to `input = "v2"` and run `terraform plan`. Even though `ignore_changes = [content]` is active, `local_file.config` IS forced to replace (`-/+`) because `replace_triggered_by = [terraform_data.release_trigger]` fired!
5. Test **`prevent_destroy`**: uncomment `prevent_destroy = true` inside `local_file.config`, then run `terraform destroy`. Terraform refuses with an error protecting the resource. Re-comment the line and run `terraform destroy -auto-approve` to clean up.

### 4f.4: Mini-Quiz: Resource Dependencies and Lifecycle

#### Question O4-MQ16 (`4f` | `true-false`)
True or False: The `depends_on` meta-argument can be used inside a `data` block.

#### Question O4-MQ17 (`4f` | `single`)
Which `lifecycle` argument causes Terraform to return an error if a plan would destroy a critical resource?
- A. `create_before_destroy`
- B. `prevent_destroy`
- C. `ignore_changes`
- D. `replace_triggered_by`

#### Question O4-MQ18 (`4f` | `multi(2)`)
In which TWO situations does Terraform automatically create an implicit dependency? (Select TWO)
- A. When a resource references an attribute exported by another resource.
- B. When two resources share the same `provider` block.
- C. When a resource references a data source whose arguments reference a managed resource.
- D. When two resources are defined in the same `.tf` file.

<details>
<summary>Show Answers (4f Mini-Quiz)</summary>

- **O4-MQ16: True**
  - **Explanation:** `depends_on` works in `resource`, `data`, and `module` blocks. Putting `depends_on` on a `data` block tells Terraform to wait until the referenced resource finishes before reading the data source (which also means if that upstream resource has pending changes, Terraform defers reading the data source until apply time).
  - **Source:** [The `depends_on` Meta-Argument (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/depends_on)

- **O4-MQ17: B (`prevent_destroy`)**
  - **Explanation:** Setting `prevent_destroy = true` tells Terraform to abort with an error whenever a plan tries to destroy or replace that resource. `create_before_destroy` changes replacement ordering, `ignore_changes` skips drift on specified attributes, and `replace_triggered_by` forces replacement when another managed resource changes.
  - **Source:** [The `lifecycle` Meta-Argument (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/lifecycle)

- **O4-MQ18: A, C**
  - **Explanation:** Terraform builds implicit dependencies purely from expression references, such as a resource reading another resource's attribute (**A**) or reading a data source that itself references a managed resource (**C**). Simply sharing a provider (**B**) or sitting in the same `.tf` file (**D**) does NOT create any ordering dependency between two resources.
  - **Source:** [Resource Dependencies (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/depends_on)

</details>

---

## Objective 4g: Validate configuration using custom conditions

*Primary sources: [Custom Conditions (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/custom-conditions), [Checks (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/checks)*

Have you ever run `terraform apply`, waited four minutes for a cloud API to chug along, and then watched it explode with a cryptic error like `InvalidParameterValue: Invalid AMI architecture for instance type`?

Custom conditions exist so you can catch bad assumptions early and give your teammates human-friendly error messages instead of cryptic provider failures. Think of them as four different checkpoints on an airport journey:

1. **Variable `validation`** is checking your passport before you even leave home (validating inputs up front).
2. **`precondition`** is checking your boarding pass at the gate before letting you onto the plane (checking assumptions right before creating or reading an object).
3. **`postcondition`** is inspecting your luggage on the carousel right after landing before taking it to your hotel (verifying guarantees right after an object is created or read).
4. **`check` block** is a friendly status alert on your phone telling you the hotel Wi-Fi is slow (a non-blocking health warning at the end of `plan` and `apply`).

### 4g.1: Comparing All Four Validation Mechanisms

This four-way comparison is one of the highest-yield tables in Objective 4. Memorize which ones **block** with an error vs which one **warns**, and where each block is allowed to live.

| Feature | Input Variable `validation` | `precondition` | `postcondition` | `check` block (`assert`) |
|---|---|---|---|---|
| **Introduced in** | Terraform 0.13 (cross-object refs in 1.9+) | Terraform 1.2 | Terraform 1.2 | Terraform 1.5 |
| **Where defined** | Inside `variable {}` | Inside `resource`/`data` `lifecycle {}`, or directly inside `output {}` | Inside `resource`/`data` `lifecycle {}` (NOT `output`) | Top-level `check "<name>" {}` block |
| **Can use `self`?** | No | No | Yes (refers to the created/read resource or data instance) | No |
| **Can contain a scoped `data` source?** | No | No | No | Yes (one optional `data` block scoped only to that `check`) |
| **When evaluated** | During `plan` (and `apply` if value depends on apply-time data) | **Before** evaluating/creating/updating the object | **After** creating/updating the resource or reading the data source | At the **end** of `plan` and `apply` |
| **Failure behaviour** | **Hard error** (blocks operation) | **Hard error** (blocks object creation/reading/output) | **Hard error** (stops dependent changes; does **NOT** roll back the resource!) | **Warning only** (never blocks `plan` or `apply`) |
| **Best use case** | Catching invalid caller inputs early with clear rules | Enforcing assumptions before provisioning or exporting an output | Guaranteeing real-world attributes after creation/read | Continuous infrastructure health assertions and drift monitoring |

### 4g.2: Input Variable Validation

Add one or more `validation` blocks inside a `variable` block. Each block requires a boolean `condition` and a clear `error_message`:

```hcl
variable "instance_type" {
  type        = string
  description = "EC2 instance type (must belong to the t3 family)."

  validation {
    condition     = can(regex("^t3\\.", var.instance_type))
    error_message = "Only t3 instance types are permitted in this environment."
  }
}
```

- You can declare **multiple** `validation` blocks on one variable; if several fail, Terraform reports all failed error messages together.
- Starting in **Terraform 1.9**, variable `validation` conditions can reference other input variables, `locals`, and `data` sources (prior to 1.9, they could only reference the variable being validated).

### 4g.3: `precondition` and `postcondition`

`precondition` and `postcondition` blocks live inside a `lifecycle` block for `resource` and `data` blocks. An `output` block also supports `precondition` directly (without a `lifecycle` wrapper) to guarantee a module never exports a broken output value.

```hcl
resource "aws_instance" "web" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.instance_type

  lifecycle {
    # Runs BEFORE creating or updating the instance
    precondition {
      condition     = data.aws_ami.ubuntu.architecture == "x86_64"
      error_message = "Selected AMI must use the x86_64 architecture."
    }

    # Runs AFTER creating or updating the instance (can inspect `self`)
    postcondition {
      condition     = self.public_ip != null && self.public_ip != ""
      error_message = "Web instance must receive a public IP address."
    }
  }
}

output "bucket_name" {
  value = aws_s3_bucket.data.bucket

  precondition {
    condition     = length(aws_s3_bucket.data.bucket) <= 63
    error_message = "S3 bucket name must be 63 characters or fewer."
  }
}
```

> **CRITICAL EXAM TRAP: Postconditions do NOT roll back!**
> If a resource `postcondition` fails after `aws_instance.web` is created, Terraform **does NOT destroy or roll back** the EC2 instance. Terraform saves the newly created instance in state, prints your `error_message`, and **halts the apply** so downstream resources that depend on `aws_instance.web` do not get created on top of a broken instance. You then fix the configuration and re-apply.

### 4g.4: `check` Blocks and Continuous Validation (Terraform 1.5+)

Sometimes you want to verify that the whole system actually works, like checking whether your newly deployed website returns HTTP 200 or whether an SSL certificate is still valid, **without** breaking your deployment pipeline if a transient health check blips.

That is what a top-level `check` block does:

```hcl
check "website_health" {
  # Scoped data source: accessible ONLY inside this check block
  data "http" "homepage" {
    url = "https://${aws_instance.web.public_dns}"
  }

  assert {
    condition     = data.http.homepage.status_code == 200
    error_message = "Website returned status ${data.http.homepage.status_code} instead of 200."
  }
}
```

Key exam rules for `check` blocks:

- `check` blocks run **last**, at the end of `terraform plan` and `terraform apply`.
- A failed `assert` (or even a failed read on its scoped `data` source) produces a **warning**, NEVER a hard error. Your `plan` and `apply` still exit `0`.
- A `check` block may contain at most one optional **scoped `data` source**. Nothing outside that `check` block can reference that scoped `data` source.
- **Continuous Validation in HCP Terraform:** When enabled on an HCP Terraform workspace, HCP Terraform re-evaluates your `check` blocks on a recurring schedule (even when nobody is running `apply`) and alerts your team if real-world infrastructure drifts out of compliance. We will revisit this in [Objective 8](./08-Hcp-Terraform-1.md).

### 4g.5: Hands-On Lab: Variable Validation, Pre/Postconditions, and `check` Blocks

**Runnable example:** [`examples/04g-custom-conditions/`](./examples/04g-custom-conditions/) (`✅ validated (fmt+validate, Terraform 1.15.8)`, `▶️ executed locally (Terraform 1.15.8)`).

Inspect [`variables.tf`](./examples/04g-custom-conditions/variables.tf) and [`main.tf`](./examples/04g-custom-conditions/main.tf) to see all four custom condition types working together locally.

**Steps:**

1. Initialize the working directory:
   ```bash
   cd examples/04g-custom-conditions
   terraform init
   ```
2. Trigger **variable `validation`** with an uppercase filename:
   ```bash
   terraform plan -var="file_name=BAD.txt"
   ```
   Terraform immediately stops with your custom error message (`File name must contain only lowercase letters and end with .txt.`).
3. Trigger the **resource `precondition`** with the reserved filename:
   ```bash
   terraform plan -var="file_name=reserved.txt"
   ```
   Variable validation passes (it is lowercase `.txt`), so Terraform moves on and catches it at the `precondition` gate!
4. Run a clean apply using the default `"good.txt"`:
   ```bash
   terraform apply -auto-approve
   ```
   All four gates pass: variable `validation`, resource `precondition`, resource `postcondition`, output `precondition`, and the `check "file_content_matches"` assertion.
5. Simulate real-world drift to see the **`check` block warning**: overwrite `good.txt` with short text and run a refresh-only plan:
   ```bash
   printf "short" > good.txt
   terraform plan -refresh-only
   ```
   Notice that `terraform plan` does **not** fail with an error; instead, it emits a warning from `check "file_content_matches"` without blocking the run. (If you run a normal `terraform plan` after editing or deleting `good.txt`, Terraform notices `local_file.data` has a pending change to restore the file and warns `Check block assertion known after apply`, waiting until apply restores the file before re-checking.)
6. Clean up:
   ```bash
   terraform destroy -auto-approve
   ```

### 4g.6: Mini-Quiz: Custom Conditions

#### Question O4-MQ19 (`4g` | `true-false`)
True or False: A failed `precondition` on a managed resource stops `terraform apply` from creating that resource.

#### Question O4-MQ20 (`4g` | `single`)
Which Terraform validation mechanism emits a warning instead of an error when its condition evaluates to `false`?
- A. Input variable `validation` block
- B. Resource `precondition` block
- C. Resource `postcondition` block
- D. `check` block `assert`

#### Question O4-MQ21 (`4g` | `multi(2)`)
Where can you define a `precondition` block? (Select TWO)
- A. Inside a `variable` block
- B. Inside a `resource` `lifecycle` block
- C. Inside a `data` `lifecycle` block
- D. Inside a `provider` block

<details>
<summary>Show Answers (4g Mini-Quiz)</summary>

- **O4-MQ19: True**
  - **Explanation:** A `precondition` is a hard gate evaluated before Terraform creates or updates the resource. If the condition returns `false`, Terraform produces an error and refuses to create that resource.
  - **Source:** [Custom Conditions (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/custom-conditions#preconditions-and-postconditions)

- **O4-MQ20: D (`check` block `assert`)**
  - **Explanation:** Only `check` block assertions are non-blocking warnings. Variable `validation`, `precondition`, and `postcondition` all halt execution with an error when they fail.
  - **Source:** [Checks (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/checks)

- **O4-MQ21: B, C**
  - **Explanation:** Both `resource` blocks (**B**) and `data` blocks (**C**) support `precondition` (and `postcondition`) inside their `lifecycle {}` block. Note that `output` blocks also support `precondition` directly (without `lifecycle`). `variable` blocks (**A**) use `validation {}`, and `provider` blocks (**D**) do not support `precondition`.
  - **Source:** [Custom Conditions (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/custom-conditions#preconditions-and-postconditions)

</details>

---

## Objective 4h: Understand best practices for managing sensitive data, including secrets management with Vault

*Primary sources: [Manage Sensitive Data (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data), [Ephemeral Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data/ephemeral), [Write-Only Arguments (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data/write-only), [Vault Provider Tutorial](https://developer.hashicorp.com/terraform/tutorials/secrets/secrets-vault)*

Here is the single biggest "aha!" moment in Terraform security, and it trips up almost every beginner until they see it with their own eyes:

Imagine writing your bank PIN on a sticky note and sticking a piece of black tape over the sticky note on your monitor so nobody walking by can read it. You feel safe, right? Now imagine you also photocopied the sticky note **without** the tape and left the copy on the office printer.

In Terraform, **`sensitive = true` is just the black tape on your monitor**, and **`terraform.tfstate` is the photocopy on the office printer**.

Understanding the difference between redacting CLI output (`sensitive`), keeping secrets out of state completely (`ephemeral` and write-only arguments), encrypting remote state, and injecting dynamic secrets with HashiCorp Vault is one of the defining topics of the Terraform Associate (004) exam.

### 4h.1: `sensitive = true` (Redaction Only, Still in State!)

You can mark input variables and outputs with `sensitive = true`:

```hcl
variable "db_password" {
  type      = string
  sensitive = true
}

output "db_password" {
  value     = aws_db_instance.master.password
  sensitive = true
}
```

What `sensitive = true` **actually does**:
- Redacts the value as `(sensitive value)` or `<sensitive>` in `terraform plan`, `terraform apply`, and HCP Terraform UI logs.
- **Propagates** automatically to any expression that references the sensitive value (if you try to export a sensitive value in an `output` block without also setting `sensitive = true` on that output, Terraform refuses with an error).
- Can be intentionally bypassed by running `terraform output -raw db_password` or `terraform output -json` (if the user has access to state).

What `sensitive = true` **does NOT do**:
- It does **NOT** encrypt the value in `terraform.tfstate`.
- It does **NOT** stop the value from being written in **plaintext** inside `terraform.tfstate` and saved binary plan files (`tfplan`).

### 4h.2: Ephemeral Values and `ephemeral` Resources (Terraform 1.10+)

For years, Terraform practitioners had to treat state files like nuclear material because every resource password or API token landed inside `terraform.tfstate`. Starting in **Terraform 1.10**, HashiCorp introduced **ephemeral values** to solve this at the language level.

An **ephemeral value** exists ONLY in memory during the current Terraform operation (`plan` or `apply`). Terraform guarantees it is **never written to state files and never written to saved plan files**.

Ephemeral values come from four places:

1. **Ephemeral input variables:** `variable "db_password" { type = string; ephemeral = true }`
2. **`ephemeral` resource blocks:** A brand-new top-level block type alongside `resource` and `data`! Ephemeral resources are **opened** at the start of an operation, used during the run, and **closed** when the operation finishes (for example, `ephemeral "random_password"` or `ephemeral "vault_kv_secret_v2"`).
3. **Implicitly ephemeral `locals`:** Any local value that references an ephemeral value automatically becomes ephemeral.
4. **Child module `ephemeral = true` outputs:** A **child module** can declare `output "session_token" { value = ...; ephemeral = true }` to pass an ephemeral value back to its caller. (**Exam nuance:** Root module outputs CANNOT be `ephemeral = true`, because root outputs are persisted to state!)

Because Terraform refuses to leak ephemeral values into state or plan files, you can **ONLY** reference an ephemeral value in these **7 valid contexts**:

1. **Write-only arguments** (`*_wo`) on managed resources (Terraform 1.11+)
2. Another **`ephemeral = true` input variable** (for example, passing it into a child module)
3. **`locals` blocks** (the local automatically becomes ephemeral)
4. Other **`ephemeral` resource blocks**
5. **`ephemeral = true` outputs** in **child modules**
6. **`provider` configuration blocks** (such as passing a short-lived cloud token to configure a provider)
7. **`provisioner` and `connection` blocks** (such as passing an SSH key or password during bootstrapping)

If you try to pass an ephemeral value into a regular persistent resource argument (like `local_file.content` or `aws_db_instance.password`), Terraform stops you at validate/plan time with an error!

### 4h.3: Write-Only Arguments (Terraform 1.11+)

Okay, if ephemeral values cannot be passed to normal resource arguments, how do you actually set a database password without putting it in state?

Enter **write-only arguments** (Terraform 1.11+). Provider authors mark secret arguments as write-only (commonly ending with the `_wo` suffix, such as `password_wo`). Terraform sends the write-only value to the cloud provider's API during `apply`, and then immediately discards it so it **never lands in `terraform.tfstate` or any plan file**.

There is one clever catch: because Terraform does **not** store `password_wo` in state, Terraform cannot compare the new password to the old password on your next `plan` to tell whether you rotated it! That is why write-only arguments are paired with a non-sensitive **version trigger argument** (such as `password_wo_version`):

*Cloud snippet (`🧪 syntax-only` | Provider: `hashicorp/aws` + `hashicorp/random` | Auth: AWS credentials | Cost: RDS `db.t3.micro` incurs hourly charges if applied | Cleanup: `terraform destroy`)*

```hcl
ephemeral "random_password" "db_password" {
  length           = 20
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

resource "aws_db_instance" "master" {
  identifier     = "prod-orders-db"
  engine         = "postgres"
  instance_class = "db.t3.micro"
  username       = "app_admin"

  # Write-only secret: sent to AWS API, NEVER stored in state or plan!
  password_wo         = ephemeral.random_password.db_password.result
  password_wo_version = 1 # Increment to 2 whenever you want to rotate the password
}
```

Whenever you want to rotate the database password, bump `password_wo_version` from `1` to `2` and run `terraform apply`. Terraform sees the version number changed, opens a fresh ephemeral password, sends it via `password_wo`, and still keeps the password completely out of state!

### 4h.4: Comparing `sensitive`, `ephemeral`, and Write-Only Arguments

| Feature | `sensitive = true` | `ephemeral = true` / `ephemeral` block | Write-Only Argument (`*_wo`) |
|---|---|---|---|
| **Introduced in** | Terraform 0.14+ | Terraform 1.10+ | Terraform 1.11+ |
| **Redacted in CLI / UI?** | Yes (`(sensitive value)`) | Yes (never shown or saved in plan) | Yes (never shown or saved in plan) |
| **Stored in `terraform.tfstate`?** | **YES (plaintext!)** | **No** | **No** |
| **Stored in saved plan (`tfplan`)?** | **YES (plaintext!)** | **No** | **No** |
| **Where usable?** | Almost any resource argument, local, or output | Only the 7 ephemeral contexts (write-only args, providers, provisioners/connections, ephemeral vars/locals/resources/child outputs) | Specific provider-supported resource arguments |
| **How does rotation/drift work?** | Terraform diffs the value stored in state | Re-opened on each run | Increment companion version attribute (e.g., `password_wo_version`) |
| **Who defines it?** | Config author (on variables/outputs) or provider | Config author (`variable`/`output`) and provider (`ephemeral` resource) | Provider schema |

### 4h.5: Secrets Management with HashiCorp Vault (Data Source vs Ephemeral Resource)

Hardcoding static AWS access keys in Terraform or CI variables is a ticking time bomb. HashiCorp **Vault** solves this by minting **short-lived, dynamic credentials** on demand with an automatic Time-To-Live (TTL), or storing centralized secrets under strict audit logs and access policies.

There are **two patterns** to know for the 004 exam, and understanding the difference between them is pure exam gold:

#### Pattern 1: Classic Vault `data` source (short-lived, STILL written to state)

*Vault/Cloud snippet (`🧪 syntax-only` | Providers: `hashicorp/vault` + `hashicorp/aws` | Auth: `VAULT_TOKEN` or Vault auth method | Cost: Vault server + any created AWS resources | Cleanup: `terraform destroy`)*

```hcl
provider "vault" {
  address = "https://vault.example.com"
}

data "vault_aws_access_credentials" "creds" {
  backend = "aws"
  role    = "terraform-deploy-role"
}

provider "aws" {
  access_key = data.vault_aws_access_credentials.creds.access_key
  secret_key = data.vault_aws_access_credentials.creds.secret_key
}
```

- **Big win over static keys:** Vault generates temporary AWS credentials that automatically expire after their TTL, so **no long-lived keys** live in your config or state.
- **Residual catch:** Because `data "vault_aws_access_credentials"` is a regular `data` source, Terraform **still writes those short-lived credentials into `terraform.tfstate`** during the run.

#### Pattern 2: Modern Vault `ephemeral` resource (Vault provider v5.0+ and Terraform 1.10+/1.11+, NEVER written to state)

*Vault/Cloud snippet (`🧪 syntax-only` | Providers: `hashicorp/vault >= 5.0` + `hashicorp/aws` | Auth: `VAULT_TOKEN` or Vault auth method | Cost: Vault server + RDS instance if applied | Cleanup: `terraform destroy`)*

```hcl
provider "vault" {
  address = "https://vault.example.com"
}

# Ephemeral resource: fetched for this run only, NEVER stored in state or plan!
ephemeral "vault_kv_secret_v2" "db" {
  mount = "secret"
  name  = "prod/database"
}

resource "aws_db_instance" "master" {
  identifier          = "prod-orders-db"
  engine              = "postgres"
  instance_class      = "db.t3.micro"
  username            = "app_admin"
  password_wo         = ephemeral.vault_kv_secret_v2.db.data["password"]
  password_wo_version = 1
}
```

You can also use `ephemeral "vault_aws_access_credentials"` to configure `provider "aws"` with short-lived dynamic credentials that **never touch `terraform.tfstate` at all**. Combining **Vault ephemeral resources** + **write-only arguments** is the gold-standard secretless-state pattern in Terraform 1.12.

### 4h.6: Complete Sensitive-Data Best Practices Checklist

Even when using ephemeral values and Vault, always apply defence in depth:

- **Encrypt state at rest and lock down access:** Use a remote backend with encryption and strict IAM/RBAC, such as **HCP Terraform** (encrypted at rest and in transit by default), **AWS S3 with SSE-KMS and native `use_lockfile = true`** state locking (remember: `dynamodb_table` is deprecated in Terraform 1.12!), **Azure Blob Storage**, or **GCS**. Enable bucket versioning for recovery.
- **Never commit secrets or secret `.tfvars` files to Git:** Add `*.tfvars` (for secret files) and `*.tfstate*` to `.gitignore`. Inject secrets via CI secret managers, `TF_VAR_*` environment variables, HCP Terraform sensitive workspace variables, or Vault.
- **Prefer ephemeral + write-only + Vault dynamic secrets:** Eliminate static credentials and keep secret values out of state files whenever your providers support it.
- **Avoid leaking secrets in logs or CLI:** Be cautious with `TF_LOG=TRACE` (debug logs can dump provider API payloads containing secrets!) and remember that `terraform output -json` prints sensitive outputs in plain text.

### 4h.7: Hands-On Lab: Proving `sensitive` vs `ephemeral` in Local State

**Runnable example:** [`examples/04h-sensitive-ephemeral/`](./examples/04h-sensitive-ephemeral/) (`✅ validated (fmt+validate, Terraform 1.15.8)`, `▶️ executed locally (Terraform 1.15.8)`).

Reading "sensitive is still in state, ephemeral is not" is one thing; proving it inside an actual `terraform.tfstate` file makes it impossible to forget on exam day. This lab uses [`variables.tf`](./examples/04h-sensitive-ephemeral/variables.tf), [`main.tf`](./examples/04h-sensitive-ephemeral/main.tf), and a child module [`modules/token_helper/main.tf`](./examples/04h-sensitive-ephemeral/modules/token_helper/main.tf) with `ephemeral "random_password"` (`hashicorp/random >= 3.7.0`).

**Steps:**

1. Initialize and preview:
   ```bash
   cd examples/04h-sensitive-ephemeral
   terraform init
   terraform plan
   ```
   Watch two cool details in the plan output:
   - `local_file.sensitive_demo.content` is redacted as `(sensitive value)`.
   - `module.token_helper.ephemeral.random_password.session_key` logs `Opening...` and `Closing...` right before the plan summary!
2. Apply the configuration:
   ```bash
   terraform apply -auto-approve
   ```
   Notice that `sensitive_file_content` displays `<sensitive>` in the CLI output.
3. Inspect the sensitive output directly:
   ```bash
   terraform output -raw sensitive_file_content
   echo ""
   terraform output -json
   ```
   Both commands reveal `DemoOnly-VisibleInState123`!
4. Now inspect `terraform.tfstate` directly:
   ```bash
   grep "DemoOnly-VisibleInState123" terraform.tfstate
   grep "DemoOnly-NeverInState456" terraform.tfstate || echo "Not in state!"
   grep "session_key" terraform.tfstate || echo "Ephemeral resource not in state!"
   ```
   - `DemoOnly-VisibleInState123` (`sensitive = true`) IS sitting right there in plaintext in `terraform.tfstate`!
   - `DemoOnly-NeverInState456` (`ephemeral = true`) and `session_key` (`ephemeral "random_password"`) are **100% absent** from `terraform.tfstate`!
5. *(Optional experiment)* Try changing `content = var.sensitive_demo_secret` in `main.tf` to `content = var.ephemeral_api_token` and run `terraform validate`. Terraform immediately rejects it because `local_file.content` is a persistent state-backed argument, not a write-only argument! Revert that line, then clean up:
   ```bash
   terraform destroy -auto-approve
   ```

### 4h.8: Mini-Quiz: Managing Sensitive Data

#### Question O4-MQ22 (`4h` | `true-false`)
True or False: Marking an input variable as `sensitive = true` prevents its value from being written to `terraform.tfstate`.

#### Question O4-MQ23 (`4h` | `single`)
Which Terraform language feature ensures that a variable value is omitted from both state files and saved plan files?
- A. `sensitive = true` on the variable
- B. `ephemeral = true` on the variable
- C. `sensitive = true` on the output
- D. Adding `terraform.tfvars` to `.gitignore`

#### Question O4-MQ24 (`4h` | `multi(2)`)
Which TWO practices are recommended for managing sensitive data in Terraform? (Select TWO)
- A. Store state files in an encrypted remote backend with strict access controls.
- B. Commit plaintext `.tfvars` files containing API keys into version control.
- C. Use HashiCorp Vault to inject short-lived dynamic credentials instead of static long-lived keys.
- D. Hardcode database passwords inside `locals` blocks so they are not exposed as input variables.

<details>
<summary>Show Answers (4h Mini-Quiz)</summary>

- **O4-MQ22: False**
  - **Explanation:** `sensitive = true` only hides the value from CLI and UI output. Any resource attribute or output that receives that value is still saved in plaintext inside `terraform.tfstate`.
  - **Source:** [Manage Sensitive Data (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data)

- **O4-MQ23: B (`ephemeral = true` on the variable)**
  - **Explanation:** `ephemeral = true` (introduced in Terraform 1.10) guarantees that Terraform never writes the value to state or plan files, and restricts where it can be used so it cannot leak into persistent attributes. `sensitive = true` (**A**, **C**) only redacts terminal/UI display, and `.gitignore` (**D**) only keeps files out of Git, not out of Terraform state.
  - **Source:** [Ephemeral Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data/ephemeral)

- **O4-MQ24: A, C**
  - **Explanation:** Encrypting remote state with tight access controls (**A**) protects everything stored in state, and using HashiCorp Vault for short-lived dynamic credentials (**C**, especially via Vault `ephemeral` resources) removes static long-lived keys from your workflow. Committing secret `.tfvars` files (**B**) or hardcoding passwords in `locals` (**D**) exposes credentials directly in source control.
  - **Source:** [Manage Sensitive Data (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data)

</details>

---

## How HashiCorp Can Test This (Part 2)

Here are the exact curveballs that catch people off guard on Objectives `4e` through `4h`:

1. **`count` index shifting vs `for_each` stable keys:** Expect a scenario where a teammate removes an item from the middle of a list used with `count` and asks why Terraform plans to recreate unrelated resources. Answer: index shifting; switch to `for_each` with a map or `toset()`.
2. **`dynamic` blocks vs `count`/`for_each`:** `dynamic` ONLY generates repeated **nested blocks** inside a resource/data/provider block. It never creates multiple top-level resources.
3. **`depends_on` does NOT trigger replacement:** `depends_on` only controls creation and destruction **order**. To force replacement of Resource B when Resource A changes, you need `lifecycle { replace_triggered_by = [...] }`.
4. **`replace_triggered_by` rejects data sources:** It accepts **managed resources**, resource instances, and managed resource attributes only. Never pick an option claiming it takes data sources or variables directly.
5. **Failed `postcondition` does NOT roll back:** Terraform never automatically rolls back a created resource when a `postcondition` fails. It records the created resource in state, returns an error, and stops dependent resources from proceeding.
6. **`check` blocks warn, never fail:** If a question asks for a condition that alerts you to infrastructure drift or health failures **without** halting `terraform apply`, the answer is always a `check` block with `assert`.
7. **`sensitive` vs `ephemeral` vs write-only (`*_wo`):**
   - `sensitive = true` = CLI/UI redaction ONLY (still plaintext in state!).
   - `ephemeral = true` / `ephemeral` block (1.10+) = excluded from state and plan, restricted to 7 valid contexts (child-module outputs yes, root outputs NO).
   - Write-only arguments like `password_wo` (1.11+) = sent to API, omitted from state; requires a companion version argument (`password_wo_version`) to rotate.
8. **Vault `data` source vs Vault `ephemeral` resource:** Vault dynamic credentials eliminate *long-lived* credentials in state, and Vault `ephemeral` resources (e.g., `ephemeral "vault_kv_secret_v2"`) keep secrets out of state completely.

---

## Objective 4 Part 2 Quiz: Expressions, Dependencies, Validation, and Secrets

*These are original certification-style practice questions aligned to Terraform 1.12. Take a breath, grab a scratchpad, and record your answers for all 24 questions (`O4-Q16` to `O4-Q39`) before opening the answer key. Combined with [Part 1 (`O4-Q01` to `O4-Q15`)](./04-Terraform-configuration-part-1.md#objective-4-part-1-quiz), Objective 4 gives you **39 verified practice questions**.*

#### Question O4-Q16 (`4e` | `true-false`)
True or False: The expression `[for s in ["a", "b"] : upper(s)]` evaluates to `["A", "B"]`.

#### Question O4-Q17 (`4e` | `single`)
Which built-in Terraform function reads a file from disk and renders it using a provided map of template variables?
- A. `file()`
- B. `templatefile()`
- C. `jsonencode()`
- D. `format()`

#### Question O4-Q18 (`4f` | `multi(3)`)
Which THREE of the following are valid arguments inside a resource `lifecycle` block? (Select THREE)
- A. `create_before_destroy`
- B. `prevent_apply`
- C. `ignore_changes`
- D. `replace_triggered_by`
- E. `timeout`

#### Question O4-Q19 (`4f` | `true-false`)
True or False: The `depends_on` meta-argument can be declared inside a `module` block so that all resources in that module wait for another module or resource to complete first.

#### Question O4-Q20 (`4e` | `single`)
You have a map variable `var.tags = { env = "dev", owner = "team" }`. What does the expression `lookup(var.tags, "tier", "standard")` return?
- A. `null`
- B. An error because the key `"tier"` does not exist in `var.tags`
- C. `"standard"`
- D. `"dev"`

#### Question O4-Q21 (`4g` | `single`)
When is a `precondition` defined inside a `resource` block's `lifecycle` block evaluated?
- A. After the resource is created or updated
- B. Before the resource is created or updated
- C. Only during `terraform validate`
- D. Only when running inside HCP Terraform

#### Question O4-Q22 (`4g` | `true-false`)
True or False: A failed `check` block assertion prevents `terraform apply` from completing.

#### Question O4-Q23 (`4e` | `single`)
Which built-in Terraform function encodes a Terraform map or object into a JSON-formatted string?
- A. `jsondecode()`
- B. `jsonencode()`
- C. `yamldecode()`
- D. `tostring()`

#### Question O4-Q24 (`4h` | `multi(2)`)
Which TWO statements accurately describe `sensitive = true` on an input variable? (Select TWO)
- A. It encrypts the variable's value before writing it to `terraform.tfstate`.
- B. It redacts the value in Terraform CLI plan and apply output.
- C. It prevents the value from being passed into managed resource arguments.
- D. It propagates sensitivity to expressions and outputs that derive from the variable.

#### Question O4-Q25 (`4f` | `true-false`)
True or False: The `replace_triggered_by` lifecycle argument can reference managed resources, data sources, or specific resource attributes.

#### Question O4-Q26 (`4f` | `single`)
You need Terraform to wait 30 seconds after creating an `aws_instance` before creating a dependent `aws_route53_record` to accommodate an API propagation delay. Which approach is the standard Terraform pattern?
- A. Use `depends_on` with a `time_sleep` resource from the `hashicorp/time` provider.
- B. Add `sleep 30` inside the instance's `user_data` script.
- C. Set `create_before_destroy = true` on `aws_route53_record`.
- D. Rely on Terraform Core to automatically pause 30 seconds between all resource creations.

#### Question O4-Q27 (`4e` | `single`)
What is the result of evaluating `merge({ a = 1 }, { b = 2 })`?
- A. `{ a = 1, b = 2 }`
- B. `[{ a = 1 }, { b = 2 }]`
- C. `["a", "b"]`
- D. `[1, 2]`

#### Question O4-Q28 (`4g` | `true-false`)
True or False: Postconditions are evaluated after a resource is created or updated, and a failed postcondition automatically rolls back the resource creation or update.

#### Question O4-Q29 (`4e` | `single`)
How should you filter a list in Terraform so that only elements matching a specific condition are kept?
- A. Call the built-in `contains()` function.
- B. Use a `for` expression with an `if` clause.
- C. Call the built-in `filter()` function.
- D. Call the built-in `lookup()` function.

#### Question O4-Q30 (`4e` | `multi(2)`)
Which TWO arguments does the `templatefile()` function accept? (Select TWO)
- A. The filesystem path to the template file
- B. A list of positional values to interpolate
- C. A map of variable names and values for template substitution
- D. A boolean flag controlling HTML escaping

#### Question O4-Q31 (`4e` | `true-false`)
True or False: The `terraform console` command provides an interactive prompt for evaluating expressions and functions against your current configuration and state.

#### Question O4-Q32 (`4f` | `single`)
An external compliance tool automatically adds and updates tags on your EC2 instances after creation. You want Terraform to stop reverting those tag changes during subsequent runs. Which `lifecycle` argument should you configure?
- A. `prevent_destroy`
- B. `create_before_destroy`
- C. `ignore_changes`
- D. `replace_triggered_by`

#### Question O4-Q33 (`4g` | `multi(2)`)
Which TWO mechanisms can enforce constraints on input variable values directly within a `variable` block? (Select TWO)
- A. One or more `validation` blocks inside the `variable` block
- B. A `precondition` block inside the `variable` block
- C. Setting `sensitive = true` on the `variable` block
- D. Defining an explicit `type` constraint on the `variable` block

#### Question O4-Q34 (`4h` | `true-false`)
True or False: Using the HashiCorp Vault provider to generate dynamic AWS credentials eliminates the need to store long-lived AWS credentials in Terraform configuration or state.

#### Question O4-Q35 (`4e` | `single`)
What does `cidrsubnet("10.0.0.0/16", 8, 2)` return?
- A. `"10.0.0.2/24"`
- B. `"10.0.2.0/24"`
- C. `"10.2.0.0/16"`
- D. `"10.0.0.2/32"`

#### Question O4-Q36 (`4e` | `single`)
A team manages four IAM users using `count = length(var.usernames)` where `var.usernames = ["alice", "bob", "carol", "dave"]`. When `"bob"` is removed from the list, Terraform plans to modify or recreate `"carol"` and `"dave"`. What is the recommended fix to prevent this index-shifting behaviour?
- A. Add `create_before_destroy = true` to the IAM user resource.
- B. Replace `count` with `for_each = toset(var.usernames)` so each user is addressed by username key.
- C. Wrap `var.usernames` in `sort(var.usernames)` while keeping `count`.
- D. Move the IAM user resource into a `dynamic` block.

#### Question O4-Q37 (`4e` | `single`)
What is the primary purpose of a `dynamic` block in Terraform configuration?
- A. To generate multiple top-level `resource` blocks dynamically from a map.
- B. To dynamically generate repeatable nested configuration blocks inside a `resource`, `data`, `provider`, or `provisioner` block.
- C. To load provider plugins dynamically without running `terraform init`.
- D. To create `lifecycle` blocks conditionally at runtime.

#### Question O4-Q38 (`4h` | `single`)
You configure an `aws_db_instance` resource using the write-only `password_wo` argument fed from an `ephemeral` password source. Because Terraform does not store `password_wo` in state, how do you instruct Terraform to rotate the database password on a future apply?
- A. Run `terraform apply -refresh-only` so Terraform detects the new password.
- B. Mark `password_wo` with `sensitive = true`.
- C. Increment the companion `password_wo_version` argument in configuration and run `terraform apply`.
- D. Delete `terraform.tfstate` so Terraform regenerates the password from scratch.

#### Question O4-Q39 (`4h` | `multi(2)`)
In Terraform 1.12, in which TWO contexts is referencing an `ephemeral = true` input variable valid? (Select TWO)
- A. A write-only argument (`*_wo`) on a managed resource
- B. A standard persistent resource argument such as `local_file.content`
- C. A `provider` configuration block
- D. A root module `output` block

<details>
<summary>Show Answers and Explanations (Objective 4 Part 2 Quiz)</summary>

- **O4-Q16: True**
  - **Explanation:** The `[for s in ["a", "b"] : upper(s)]` expression loops over every string in the list, turns each one uppercase, and returns a new list: `["A", "B"]`.
  - **Source:** [For Expressions (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/for)

- **O4-Q17: B (`templatefile()`)**
  - **Explanation:** `templatefile()` reads a file and fills in its `${...}` placeholders and `%{ ... }` directives using the map you pass in. `file()` (**A**) reads a file verbatim without rendering variables, `jsonencode()` (**C**) serializes data to JSON, and `format()` (**D**) formats inline strings using `%s`/`%d` specifiers rather than reading a file.
  - **Source:** [templatefile Function (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/functions/templatefile)

- **O4-Q18: A, C, D (`create_before_destroy`, `ignore_changes`, `replace_triggered_by`)**
  - **Explanation:** Valid `lifecycle` settings are `create_before_destroy`, `prevent_destroy`, `ignore_changes`, `replace_triggered_by`, `precondition`, and `postcondition`. `prevent_apply` (**B**) does not exist, and `timeout` (**E**) is not a `lifecycle` argument (provider-specific timeouts use a separate `timeouts {}` block outside `lifecycle`).
  - **Source:** [The `lifecycle` Meta-Argument (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/lifecycle)

- **O4-Q19: True**
  - **Explanation:** Putting `depends_on` inside a `module` block tells Terraform that every resource inside that child module must wait for the listed upstream module or resource to finish first.
  - **Source:** [The `depends_on` Meta-Argument (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/depends_on)

- **O4-Q20: C (`"standard"`)**
  - **Explanation:** `lookup(map, key, default)` checks whether `key` exists in `map`. Because `"tier"` is not in `var.tags`, `lookup()` safely returns the third argument, `"standard"`, instead of crashing with an error. (Remember to always pass all three arguments: the old two-argument `lookup()` form has been deprecated since Terraform 0.7 in favour of `var.tags["env"]`.)
  - **Source:** [lookup Function (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/functions/lookup)

- **O4-Q21: B (Before the resource is created or updated)**
  - **Explanation:** Think of the prefix **pre-** as "before." Terraform evaluates a `precondition` before creating or updating the resource (as early as plan time if all inputs are known, or right before creating the resource during apply). If it fails, Terraform stops with an error.
  - **Source:** [Custom Conditions (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/custom-conditions#preconditions-and-postconditions)

- **O4-Q22: False**
  - **Explanation:** A `check` block is strictly non-blocking. When an `assert` inside a `check` block fails, Terraform prints a **warning** at the end of `plan` and `apply`, but the operation still succeeds and exits cleanly.
  - **Source:** [Checks (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/checks)

- **O4-Q23: B (`jsonencode()`)**
  - **Explanation:** `jsonencode()` takes a Terraform value (like a map, object, or list) and converts it into a JSON string, which is super handy for IAM policies and API payloads. `jsondecode()` (**A**) does the reverse (JSON string -> Terraform value), `yamldecode()` (**C**) parses YAML, and `tostring()` (**D**) only converts primitive values, not maps.
  - **Source:** [jsonencode Function (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/functions/jsonencode)

- **O4-Q24: B, D**
  - **Explanation:** `sensitive = true` hides the value from CLI and UI output (**B**) and automatically spreads that sensitive marker to any expression or output referencing it (**D**). It does **NOT** encrypt the value in `terraform.tfstate` (**A** is the classic trap!) and does **NOT** block passing it to resource arguments (**C**).
  - **Source:** [Manage Sensitive Data (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data)

- **O4-Q25: False**
  - **Explanation:** Watch out for the subtle word **"data sources"**! `replace_triggered_by` can ONLY reference **managed resources**, resource instances, or managed resource attributes. It does NOT accept data sources, variables, or locals directly.
  - **Source:** [The `lifecycle` Meta-Argument (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/lifecycle#replace_triggered_by)

- **O4-Q26: A (Use `depends_on` with a `time_sleep` resource)**
  - **Explanation:** Putting a `time_sleep` resource (from `hashicorp/time`) between the instance and the Route 53 record with `depends_on` pauses Terraform cleanly for 30 seconds before creating the DNS record. `user_data` (**B**) runs asynchronously inside the OS after AWS already reports the instance created, `create_before_destroy` (**C**) only affects replacements, and Terraform Core (**D**) never inserts arbitrary delays on its own.
  - **Source:** [The `depends_on` Meta-Argument (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/depends_on)

- **O4-Q27: A (`{ a = 1, b = 2 }`)**
  - **Explanation:** `merge()` combines multiple maps into one combined map containing all keys and values from each input map.
  - **Source:** [merge Function (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/functions/merge)

- **O4-Q28: False**
  - **Explanation:** The first half is true (postconditions run after creation/update), but the second half is a **major trap**: Terraform **never rolls back** a resource when a postcondition fails! Instead, Terraform keeps the newly created resource in state, returns an error, and stops dependent resources from being created or updated on top of it.
  - **Source:** [Custom Conditions (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/custom-conditions#preconditions-and-postconditions)

- **O4-Q29: B (Use a `for` expression with an `if` clause)**
  - **Explanation:** Terraform does not have a built-in `filter()` function (**C**). Instead, you filter lists or maps with a `for` expression and an `if` clause, such as `[for x in var.items : x if x > 10]`. `contains()` (**A**) only returns a single `true`/`false`, and `lookup()` (**D**) fetches one key from a map.
  - **Source:** [For Expressions (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/for#filtering-elements)

- **O4-Q30: A, C**
  - **Explanation:** `templatefile(path, vars)` takes exactly two arguments: the path to the template file (**A**) and a map of variable assignments (**C**). It does not take a positional list (**B**) or an escaping boolean (**D**).
  - **Source:** [templatefile Function (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/functions/templatefile)

- **O4-Q31: True**
  - **Explanation:** `terraform console` opens a read-only interactive shell where you can test HCL expressions, `for` loops, and built-in functions directly against your current config and state without changing any infrastructure.
  - **Source:** [Command: console (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/console)

- **O4-Q32: C (`ignore_changes`)**
  - **Explanation:** Setting `ignore_changes = [tags]` tells Terraform not to overwrite tag differences made outside Terraform after creation. `prevent_destroy` (**A**) blocks deletion, `create_before_destroy` (**B**) flips replacement order, and `replace_triggered_by` (**D**) forces replacements.
  - **Source:** [The `lifecycle` Meta-Argument (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/lifecycle#ignore_changes)

- **O4-Q33: A, D**
  - **Explanation:** Inside a `variable` block, you enforce input rules using `validation {}` blocks (**A**) and `type` constraints (**D**). `precondition` blocks (**B**) belong in resources, data sources, or outputs (not variables), and `sensitive = true` (**C**) only redacts display output without validating values.
  - **Source:** [Input Variables (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/values/variables)

- **O4-Q34: True**
  - **Explanation:** Vault's AWS secrets engine generates short-lived credentials with a TTL on demand, so you never store long-lived static AWS keys in config or state. Remember the extra 004 nuance: a classic Vault `data` source still writes those short-lived credentials into state during the run, whereas a Vault `ephemeral` resource (Vault provider v5.0+) keeps even the short-lived credentials completely out of state and plan files!
  - **Source:** [Inject Secrets into Terraform Using the Vault Provider](https://developer.hashicorp.com/terraform/tutorials/secrets/secrets-vault)

- **O4-Q35: B (`"10.0.2.0/24"`)**
  - **Explanation:** Start with `10.0.0.0/16` (16 network bits). The second argument (`8`) adds 8 more network bits, giving `/24` (the third octet becomes the subnet number). The third argument (`2`) selects subnet #2 (counting from `0`: `.0.0/24`, `.1.0/24`, `.2.0/24`), producing `"10.0.2.0/24"`.
  - **Source:** [cidrsubnet Function (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/functions/cidrsubnet)

- **O4-Q36: B (Replace `count` with `for_each = toset(var.usernames)`)**
  - **Explanation:** With `count`, removing `"bob"` at index `1` shifts `"carol"` from `[2]` to `[1]` and `"dave"` from `[3]` to `[2]`, causing Terraform to modify or recreate them. Switching to `for_each = toset(var.usernames)` keys each resource by its stable username (`["alice"]`, `["carol"]`, `["dave"]`), so deleting `"bob"` touches only `["bob"]`. Neither `create_before_destroy` (**A**) nor `sort()` (**C**) stops index shifting, and `dynamic` (**D**) is for nested blocks, not top-level resources.
  - **Source:** [The `for_each` Meta-Argument (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/for_each)

- **O4-Q37: B (Dynamically generate repeatable nested configuration blocks)**
  - **Explanation:** A `dynamic` block loops over a collection to produce repeated nested blocks (like multiple `ingress` rules inside one `aws_security_group`). To create multiple top-level resources (**A**), use `count` or `for_each`. `dynamic` does not download providers (**C**) and cannot generate `lifecycle` meta-argument blocks (**D**).
  - **Source:** [Dynamic Blocks (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/dynamic-blocks)

- **O4-Q38: C (Increment `password_wo_version` and run `terraform apply`)**
  - **Explanation:** Because Terraform never stores `password_wo` in state, it cannot diff the password value itself. Providers pair write-only arguments with a non-sensitive version counter like `password_wo_version`: bumping that number (for example, from `1` to `2`) signals Terraform to send the new write-only password on the next `apply`. Refreshing (**A**) does not rotate secrets, `sensitive = true` (**B**) is unrelated, and deleting state (**D**) would orphan all your managed infrastructure!
  - **Source:** [Write-Only Arguments (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data/write-only)

- **O4-Q39: A, C**
  - **Explanation:** Ephemeral values can ONLY be used where Terraform guarantees they will never leak into state or plan files: write-only resource arguments (**A**), `provider` blocks (**C**), `provisioner`/`connection` blocks, `locals` (implicitly ephemeral), other `ephemeral` variables/resources, and **child module** `ephemeral = true` outputs. Persistent resource arguments (**B**) and root module outputs (**D**) are written to state, so Terraform rejects ephemeral values there.
  - **Source:** [Ephemeral Values (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data/ephemeral)

</details>

---

## Quick Revision Summary

- **`4e` Expressions & Functions:** Use `for_each` over `count` whenever items have distinct identities so removing one item never shifts indices. Use `dynamic` blocks sparingly for repeated **nested** blocks. Filter lists with `[for x in list : x if cond]`. Use `templatefile(path, map)` for templates and `lookup(map, key, default)` with all 3 arguments. Provider-defined functions (`1.8+`) use `provider::<name>::<fn>()`.
- **`4f` Dependencies & Lifecycle:** Prefer implicit attribute references; use `depends_on` only for hidden ordering dependencies (it does NOT force replacement). `lifecycle` supports `create_before_destroy`, `prevent_destroy`, `ignore_changes`, and `replace_triggered_by` (`1.2+`, managed resources and their attributes ONLY, never data sources).
- **`4g` Custom Conditions:** Variable `validation` (`0.13+`), `precondition` (`1.2+`), and `postcondition` (`1.2+`) all fail with **errors** (and a failed `postcondition` does **NOT** roll back!). `check` blocks (`1.5+`) run at the end of `plan`/`apply`, can host one scoped `data` source, and emit **warnings** only.
- **`4h` Sensitive Data & Vault:** `sensitive = true` redacts CLI/UI output ONLY (still plaintext in state!). `ephemeral` values and `ephemeral` resources (`1.10+`) stay out of state/plan and work in 7 valid contexts (child-module outputs yes, root outputs no). Write-only arguments (`1.11+`, e.g., `password_wo`) pair with a version trigger (`password_wo_version`) for rotation. Vault dynamic credentials remove long-lived keys, and Vault `ephemeral` resources (Vault provider `v5.0+`) keep secrets out of state completely. Encrypt remote state and use S3 `use_lockfile = true`.

---

## Official References

- [Expressions (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions)
- [Dynamic Blocks (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/dynamic-blocks)
- [Built-in Functions (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/functions)
- [The `for_each` Meta-Argument (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/for_each)
- [The `depends_on` Meta-Argument (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/depends_on)
- [The `lifecycle` Meta-Argument (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/meta-arguments/lifecycle)
- [Custom Conditions (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/expressions/custom-conditions)
- [Checks (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/checks)
- [Manage Sensitive Data (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data)
- [Ephemeral Values (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data/ephemeral)
- [Write-Only Arguments (Terraform v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/manage-sensitive-data/write-only)
- [Inject Secrets into Terraform Using the Vault Provider](https://developer.hashicorp.com/terraform/tutorials/secrets/secrets-vault)

---

> **Checkpoint before you move on:** You just conquered **Objective 4**, the largest and densest objective in the entire Terraform Associate (004) blueprint! If your brain feels like it has three nested `for` expressions running inside a `lifecycle` block while trying to remember whether a secret is `sensitive` or `ephemeral`, take a victory lap anyway because you earned it. (And speaking of nesting, wait until you meet modules next: *"Do you love me, parent module?" asks the child. The parent replies, "I reference you deeply, just please do not create a circular dependency!"*)
>
> **Scored under 70% on this Part 2 quiz?** Seriously, do not sweat it. Objective 4 Part 2 is where almost everyone hits their biggest wall on the first pass. Even I had to run `terraform console` and re-read `ephemeral` vs `sensitive` and `postcondition` vs `check` multiple times before the pieces finally snapped together. Step away for a breather, grab a coffee or stretch your legs, and replay the four local labs (`04e` to `04h`) once more. Watching Terraform actually open an ephemeral resource and block a bad filename makes these rules stick for good.

Next up: [Objective 5: Terraform Modules](./05-Terraform-modules.md)
