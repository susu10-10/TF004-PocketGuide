[← README](./README.md) | [Next: Objective 2: Terraform fundamentals →](./02-Terraform-fundamentals.md)

# Objective 1: Infrastructure as Code (IaC) with Terraform

Before you touch a single Terraform command, you need to understand *why* teams stopped clicking buttons in cloud dashboards and started writing infrastructure as code. If you have never set up a cloud server, a network, or a database before, do not worry. We start from plain English and build up step by step (and whenever a cloud acronym like VPC, S3, or IAM pops up, you can also check the [Beginner Cloud Glossary](./Glossary.md) anytime).

## Learning Objectives

- [**Objective 1a:** Explain what IaC is](#objective-1a-explain-what-iac-is)
- [**Objective 1b:** Describe the advantages of IaC patterns](#objective-1b-describe-the-advantages-of-iac-patterns)
- [**Objective 1c:** Explain how Terraform manages multi-cloud, hybrid cloud, and service-agnostic workflows](#objective-1c-explain-how-terraform-manages-multi-cloud-hybrid-cloud-and-service-agnostic-workflows)
- [**Hands-On Lab:** Manage a local file as code (`examples/01-iac-local-file/`)](#hands-on-lab-manage-a-local-file-as-code)
- [**How HashiCorp Can Test This**](#how-hashicorp-can-test-this)
- [**Objective 1 Quiz (25 Questions)**](#objective-1-quiz)
- [**Quick Revision Summary**](#quick-revision-summary)
- [**Official References**](#official-references)

---

## Objective 1a: Explain what IaC is

*Sources: [What is Terraform? (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x), [Introduction to Infrastructure as Code](https://developer.hashicorp.com/terraform/tutorials/aws-get-started/infrastructure-as-code)*

### 1a.1: From ClickOps to Blueprints

Imagine you are asked to build a house. You have two ways to go about it:

1. **Manual work (the old way):** You drive to the timber yard, grab wood, and start nailing walls together. You call the electrician and describe where the sockets go from memory. Six months later, someone asks for an identical guest house. Will it come out the same? Not a chance. You will forget the exact measurements, pick different switches, and swear you used different hinges last time.
2. **A blueprint (IaC):** You draw a precise, written blueprint and hand it to a crew that follows it to the millimetre. Six months later, you hand over the same blueprint and get the exact same house.

Now translate that to IT. Suppose your company hires a new developer on Monday morning and asks you to spin up a test copy of your web app: two servers, a database, and a firewall rule. Doing that by clicking through 40 screens in a cloud website is called **ClickOps**. It works once, slowly, until you miss one tiny checkbox and spend the entire afternoon wondering why the test site cannot talk to the database.

**Infrastructure as Code (IaC)** fixes that by letting you describe your infrastructure (servers, networks, databases, DNS records, and even local files) in plain text files that a tool can read and execute. Because your infrastructure is now just text files, you can treat it like application software:

- Save it in **Git** (a Version Control System, or VCS, that tracks every edit like "Track Changes" for code) so you always know who changed what and why.
- Review changes with teammates before they touch live systems.
- Reuse the same definition to build identical development, staging, and production environments.
- Let automated pipelines (**CI/CD**, software that tests and deploys code automatically when you push to Git) check and apply changes safely.

### 1a.2: Terraform's Role: Declarative vs. Imperative

There are two ways to tell a computer to build something:

- **Imperative (step-by-step instructions):** "Walk 10 steps. Turn left. Pick up the hammer. Hit the nail three times." Think of a Bash shell script or a list of manual cloud CLI commands. You spell out *how* to do every step in order. If you run the same script twice, the second run often crashes because the nail is already hammered in, or worse, it creates a second duplicate server that you now pay for every month.
- **Declarative (describing the finished result):** "There shall be one nail hammered flush into this wall." You describe *what* the finished setup should look like, and the tool figures out *how* to get there.

Terraform is a **declarative** tool. You write your desired end state in **HCL** (HashiCorp Configuration Language), a human-friendly syntax designed specifically for infrastructure. Terraform looks at what you asked for, checks what already exists, and works out the exact steps on its own.

| Aspect | Imperative (Procedural) | Declarative (Terraform HCL) |
|---|---|---|
| What you write | Exact steps in order (**how**) | Desired final setup (**what**) |
| Everyday examples | Bash scripts, raw cloud CLI scripts | Terraform (HCL), CloudFormation |
| Dependency order | You must sort every step manually | Terraform builds a dependency graph automatically |
| Running it twice | Can fail or create duplicates unless you code checks | Converges cleanly to the declared setup |

Here is a tiny example so you can see how readable HCL is. No cloud account needed; this just manages a text file on your own computer:

```hcl
resource "local_file" "welcome" {
  filename = "${path.module}/welcome.txt"
  content  = "Managed by Terraform"
}
```

Notice what is missing: there is no `if file does not exist, create it` logic. If `welcome.txt` is missing, Terraform creates it. If it already exists with that exact text, Terraform does nothing and smiles politely.

**Watch out for these beginner traps:**

- **HCL does not run top to bottom like a recipe.** Put a network block at the bottom of your file and a server block at the top, and Terraform still creates the network first because it reads all `.tf` files together and maps out what depends on what.
- **IaC is not "public cloud only".** You can use IaC for private company data centres, software tools like GitHub, and even files sitting on your laptop.

---

## Objective 1b: Describe the advantages of IaC patterns

*Sources: [Why Terraform? (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x), [Terraform Use Cases (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x/use-cases)*

### 1b.1: Why Teams Actually Bother with IaC

Nobody wakes up excited to learn a new tool just for fun. Teams adopt IaC because manual infrastructure breaks in expensive, stressful ways. A tired engineer clicking the wrong button at 4:45 PM on a Friday can wipe out a firewall rule and take a whole checkout page offline.

Putting infrastructure in code solves five everyday problems:

1. **Speed and environment parity:** Need a fresh staging environment that matches production? Instead of spending two days clicking menus, you run your Terraform code and have an identical setup in minutes. That kills the classic "it worked on my laptop" excuse.
2. **Auditability and teamwork:** When your infrastructure lives in Git, every change has a pull request, a reviewer, a commit message, and a timestamp. If someone doubled the database size last Tuesday, `git log` tells you who did it and why. ClickOps gives you detective work and finger-pointing.
3. **A built-in safety net (`terraform plan`):** Before Terraform touches anything real, `terraform plan` shows you a clear dry-run preview of every creation, edit, and deletion. You catch the scary "1 database will be destroyed" message *before* it ruins your weekend.
4. **Reusability (modules):** Write a tested blueprint for a secure web server once, package it as a **module** (Objective 5), and reuse it across 50 projects instead of copy-pasting the same code 50 times.
5. **Automated guardrails:** Because infrastructure is text, CI/CD pipelines can automatically check formatting, run tests, and enforce security policies (using Policy-as-Code tools like Sentinel or Open Policy Agent) before anyone is allowed to apply changes.

### 1b.2: Idempotency (and Where It Breaks Down)

**Idempotency** sounds like a word invented to win at Scrabble, but the idea is simple: *run the exact same configuration 1 time or 100 times, and you end up with the exact same infrastructure, not 100 duplicate copies.*

**Scenario:** Suppose you write a Terraform file declaring one web server. You run `terraform apply` and Terraform creates that server. Five minutes later, your colleague accidentally runs `terraform apply` again on the same project. Terraform checks what is already running, sees it matches the file, and says `No changes`. Nobody gets paged, and nobody gets a surprise double cloud bill.

That said, idempotency has **real-world limits**. Repeated runs can still propose changes when:

- **Your code uses values that change every run:** For example, putting `timestamp()` into a file or tag changes the value every single second, so every `plan` sees a difference.
- **Someone changed the resource outside Terraform (drift):** If a teammate edits a server manually in the web console, the next `plan` will flag the difference.
- **The provider adds server-side defaults:** Some cloud APIs reformat or auto-fill fields behind the scenes in ways your configuration did not expect.
- **You use imperative escape hatches:** Running arbitrary shell commands via provisioners (like `local-exec`) steps outside Terraform's declarative model, so Terraform cannot track or cleanly undo what your shell script did.

### 1b.3: Provisioning, Configuration Management, and Immutability

Beginners often ask: *"If my team already uses Ansible or Puppet, why do we need Terraform?"*

Think of opening a restaurant. One crew builds the restaurant itself: walls, plumbing, gas lines, and power (**provisioning**). Another crew sets up the kitchen inside: installing ovens, stocking shelves, and arranging tables (**configuration management**).

- **Provisioning vs. configuration management (overlapping roles):** Terraform is primarily a **provisioning** tool that creates, updates, and retires infrastructure resources (networks, virtual machines, managed databases, DNS) through vendor APIs. Tools like Ansible, Chef, and Puppet focus primarily on configuring operating systems and installing software inside servers. In the real world, the two categories overlap: Ansible can also spin up cloud servers, and Terraform can pass startup scripts (like `cloud-init`) to servers. Most mature teams use them together rather than treating them as rivals.
- **Mutable vs. immutable infrastructure (operational practices):**
  - **Mutable practice:** You keep the same server running for months and edit it in place over SSH (Secure Shell, a remote command-line connection into a server) to install patches or tweak config files. Over time, servers slowly diverge into unique "snowflakes" that nobody dares to reboot.
  - **Immutable practice:** Whenever you need a change, you build a brand-new server image from code, deploy the replacement, and retire the old server.
  - **Where Terraform fits:** Terraform is **not** strictly immutable, and it does not force every change to destroy and rebuild. If a cloud API allows an in-place edit (like updating a resource tag), Terraform updates it in place (`~`). If a change cannot be done in place (like swapping a server's base operating system image), Terraform replaces the resource (`-/+` or `+/-`). Immutable infrastructure is a practice Terraform makes easy to adopt, not a rigid law.

### 1b.4: Drift and the Role of State

**Scenario:** It is 3:00 AM and an alert fires. An on-call engineer logs into the AWS web console, opens a firewall port by hand to restore traffic, and goes back to sleep. The next morning, your `.tf` files still show the old firewall rule, while the real cloud has the new port open.

That gap between your code and reality is called **drift**.

To keep track of what it built, Terraform maintains a **state file** (`terraform.tfstate`), a JSON file that maps each block in your code (like `aws_instance.web`) to the real object ID in the cloud (like `i-0a1b2c3d4e`). When you run `terraform plan`, Terraform queries the cloud API to check reality, compares it against your code and state, and shows you the exact drift. You can then choose either to revert the manual console change or update your `.tf` files to adopt it.

> Think of it this way: your **configuration** is what you *want*, **real infrastructure** is what *actually exists*, and **state** is Terraform's *memory* connecting the two. Never call state an infallible "Source of Truth", because the real world can change behind Terraform's back! And one rule we will repeat until the end of time: **never edit `terraform.tfstate` by hand.**

**Common mistakes to avoid:**

- Claiming Terraform only does immutable replacements. It updates in place whenever the provider supports it.
- Assuming IaC guarantees zero downtime or eliminates the need for peer review. Automation happily deploys a mistake at machine speed if nobody reviews the `plan`.

---

## Objective 1c: Explain how Terraform manages multi-cloud, hybrid cloud, and service-agnostic workflows

*Sources: [Terraform Use Cases (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x/use-cases), [Providers Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/providers)*

### 1c.1: One Workflow, Many Platforms

Every cloud and software vendor speaks its own API language:

- **AWS** (Amazon Web Services) speaks: `aws ec2 run-instances ...` (EC2 is AWS's virtual server service)
- **Azure** (Microsoft's cloud) speaks: `az vm create ...`
- **Datadog** (a monitoring platform) speaks: `curl -X POST https://api.datadoghq.com/...`

If you manage services across all three without a unified tool, you end up maintaining three separate CLIs, three scripting styles, and three deployment pipelines.

Terraform solves this by staying intentionally ignorant of vendor APIs. Terraform Core does not know how to create an AWS server or a Datadog dashboard. Instead, it talks to downloadable plugins called **providers** (which we explore deeply in Objective 2). When you write an `aws_instance` block, Terraform wakes up the AWS provider plugin to translate your HCL into AWS API calls. When you write a `datadog_monitor` block, Terraform wakes up the Datadog plugin.

No matter which vendor sits behind the plugin, the commands you type stay identical:

```text
Write (.tf files)  ->  terraform init  ->  terraform plan  ->  terraform apply
```

### 1c.2: Multi-Cloud vs. Hybrid Cloud vs. Service-Agnostic

These three phrases sound similar in study guides and frequently show up as exam choices. Here is how to tell them apart using real scenarios:

| Concept | Plain-English Meaning | Real-World Scenario |
|---|---|---|
| **Multi-cloud** | Managing infrastructure across **two or more public cloud providers** together. | Your startup runs its app servers on AWS, hosts BigQuery analytics on Google Cloud, and manages both in one Terraform workflow. |
| **Hybrid cloud** | Combining **private on-premises infrastructure** (servers in your own data centre) with a **public cloud**. | A hospital keeps sensitive patient databases on local VMware vSphere servers while running its public booking website on AWS. |
| **Service-agnostic workflow** | Using the exact same Terraform workflow to manage **any API-driven service**, not just cloud servers. | One Terraform project creates an AWS server, adds its DNS record in Cloudflare, sets up alerts in Datadog, and creates a GitHub repository. |

**Common mistakes to avoid:**

- **The "write once, run anywhere" myth:** Terraform gives you a *portable workflow and language*, NOT cloud-agnostic resource blocks. An `aws_instance` block will never magically spin up an Azure VM. If you move from AWS to Google Cloud, you keep the same HCL habits and `init`/`plan`/`apply` workflow, but you write Google Cloud resource blocks (`google_compute_instance`).
- **Thinking Terraform is only for DevOps engineers:** Developers, Site Reliability Engineers (SREs), and security teams all use Terraform to ship environments, wire up monitoring, and enforce compliance rules.

---

## Hands-On Lab: Manage a Local File as Code

- **Directory:** [examples/01-iac-local-file/](./examples/01-iac-local-file/main.tf)
- **Validation status:** `✅ validated (fmt+validate, Terraform 1.15.8)` · `▶️ executed locally (Terraform 1.15.8)`
- **Prerequisites:** Terraform `>= 1.12.0` installed on your computer. Zero cloud accounts, zero credit cards, zero cloud bills.

> Do not stress if every line of HCL does not click yet. We unpack providers in Objective 2 and configuration syntax in Objective 4. Right now, your only goal is to *feel* the declarative loop in action using the `hashicorp/local` provider from the public Terraform Registry.

### Step 1: Inspect `examples/01-iac-local-file/main.tf`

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

resource "local_file" "my_lesson" {
  content  = "Infrastructure as Code is declarative."
  filename = "${path.module}/lesson_1.txt"
}

output "file_greeting" {
  value = "I have created the file: ${local_file.my_lesson.filename}"
}
```

### Step 2: Run the Core Workflow

```bash
cd examples/01-iac-local-file
terraform init
terraform plan
terraform apply
```

Here is what just happened at each step:

1. `terraform init` read `required_providers`, downloaded the `hashicorp/local` plugin into a hidden `.terraform/` folder, and wrote `.terraform.lock.hcl` to pin the plugin version.
2. `terraform plan` checked whether `lesson_1.txt` existed yet, saw it did not, and previewed `+ create` without touching your disk.
3. `terraform apply` asked you to type `yes`, created `lesson_1.txt`, recorded it in `terraform.tfstate`, and printed the `file_greeting` output.

### Step 3: Peek Inside State Using the CLI

```bash
terraform state list
terraform state show local_file.my_lesson
terraform show -json > current_state.json
```

> Watch that third command! Without a saved plan file path, `terraform show -json` exports the **current state** in JSON format, not a history of your last apply. If you ever want JSON for a saved plan instead, pass the plan file path: `terraform show -json tfplan`.

### Step 4: Watch Idempotency in Action

```bash
terraform plan
```

Terraform prints:

```text
No changes. Your infrastructure matches the configuration.
```

Because `lesson_1.txt` already matches what `main.tf` asks for, Terraform does nothing.

### Step 5: Break It on Purpose (Simulate Drift)

1. Open `lesson_1.txt` in your editor, replace the text with `Someone is snooping around!`, and save.
2. Run `terraform plan`.

Because `hashicorp/local` tracks a `local_file` using a checksum of its contents as its ID, editing the file externally makes Terraform notice the mismatch during refresh and propose `+ create` to restore the exact file declared in code. (If instead you edit `content` inside `main.tf` and run `terraform plan`, Terraform proposes `-/+` destroy and recreate.)

### Step 6: Clean Up

```bash
terraform destroy
rm -f current_state.json
```

Phew! If you made it through those six steps, you have already practised declarative IaC, idempotency, state inspection, and drift detection right on your laptop without spending a single cent on cloud bills.

---

## How HashiCorp Can Test This

Objective 1 questions rarely test obscure syntax. Instead, they test whether you recognise the exact terminology and spot exaggerated marketing claims:

1. **Multi-cloud vs. hybrid cloud vs. service-agnostic:**
   - AWS + Azure or AWS + GCP = **multi-cloud**.
   - On-premises VMware/data centre + AWS/Azure = **hybrid cloud**.
   - Mixing cloud resources with SaaS (Software-as-a-Service) tools like Datadog, Cloudflare, or GitHub in one workflow = **service-agnostic workflow**.
2. **The "portable code" distractor:** Terraform provides a **unified workflow** across providers, NOT portable resource blocks. Look out for wrong options claiming you can deploy `aws_instance` onto Azure unchanged.
3. **Declarative vs. procedural wording:** HCL is **declarative** (you declare the end state). Any option calling HCL "procedural" or "imperative" is wrong.
4. **Provisioning vs. configuration management:** Terraform focuses primarily on infrastructure provisioning while Ansible/Chef/Puppet focus on in-guest configuration, though they overlap and complement each other. Avoid distractors claiming they can never be used together.
5. **Impossible IaC promises:** Real benefits are repeatability, speed, version control, auditability, and reduced human error. Immediately eliminate options promising "zero downtime guaranteed", "eliminates network latency", or "generates application source code".

---

## Objective 1 Quiz

*These are original certification-style practice questions aligned to Terraform 1.12. Write down your answers before opening **Show answers**.*

**O1-Q01** `[true-false]`
Terraform's configuration language (HCL) is procedural, requiring you to specify the exact step-by-step order of operations to reach the desired end state.
- A. True
- B. False

*Source: [What is Terraform? (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x)*

**O1-Q02** `[true-false]`
One advantage of Infrastructure as Code is that infrastructure definitions can be stored in a Version Control System (VCS) like Git to track changes, review pull requests, and audit history.
- A. True
- B. False

*Source: [Introduction to Infrastructure as Code](https://developer.hashicorp.com/terraform/tutorials/aws-get-started/infrastructure-as-code)*

**O1-Q03** `[true-false]`
When managing multiple cloud providers with Terraform, you must run different CLI subcommands (such as `terraform aws-plan` and `terraform azure-plan`) for each cloud.
- A. True
- B. False

*Source: [Terraform Use Cases (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x/use-cases)*

**O1-Q04** `[true-false]`
In Terraform, idempotency means running `terraform apply` 10 times with the same unchanged configuration creates 10 identical copies of the resources.
- A. True
- B. False

*Source: [What is Terraform? (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x)*

**O1-Q05** `[true-false]`
Infrastructure as Code defines infrastructure in human-readable, machine-executable configuration files rather than relying on manual web console clicks.
- A. True
- B. False

*Source: [Introduction to Infrastructure as Code](https://developer.hashicorp.com/terraform/tutorials/aws-get-started/infrastructure-as-code)*

**O1-Q06** `[single | command]`
Which statement best describes what `terraform plan` does?
- A. Executes provider API calls to provision new infrastructure immediately.
- B. Automatically generates a monthly cloud billing estimate for every provider.
- C. Previews the actions Terraform will take to make real infrastructure match the configuration.
- D. Formats `.tf` files according to HashiCorp's canonical style rules.

*Source: [Core Terraform Workflow (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x/core-workflow)*

**O1-Q07** `[single]`
How does Terraform interact with different cloud platforms, on-premises systems, and SaaS APIs?
- A. Through a single universal cloud API built into every vendor platform.
- B. Through cloud-specific shell scripts bundled inside Terraform Core.
- C. Through executable plugins called providers.
- D. Through a mandatory hosted proxy at `app.terraform.io`.

*Source: [Providers Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/providers)*

**O1-Q08** `[single | scenario]`
An engineering team uses Terraform to manage AWS virtual machines, Datadog monitoring dashboards, and GitHub repository settings using the same `init`, `plan`, and `apply` workflow. Which concept best describes this capability?
- A. Policy as Code
- B. Service-agnostic workflow
- C. In-guest configuration management
- D. Hybrid cloud bursting

*Source: [Terraform Use Cases (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x/use-cases)*

**O1-Q09** `[single | compare]`
What is the main advantage of a declarative IaC language like HCL over an imperative Bash script for provisioning infrastructure?
- A. Declarative languages always execute API calls faster than scripts.
- B. You describe the desired end state and let the tool calculate the required actions and dependency order.
- C. Imperative scripts cannot call cloud provider APIs.
- D. Declarative configurations never require a state file.

*Source: [What is Terraform? (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x)*

**O1-Q10** `[single | scenario]`
A Terraform configuration manages a cloud firewall rule. Someone accidentally deletes that firewall rule directly in the cloud web console. What happens the next time you run `terraform apply` (with default refresh enabled)?
- A. Terraform fails because the state file is permanently corrupted.
- B. Terraform detects during refresh that the firewall rule is missing and proposes to recreate it to match the configuration.
- C. Terraform reports no changes because the `.tf` files were not edited.
- D. Terraform automatically deletes the resource block from your `.tf` files.

*Source: [Manage Resource Drift](https://developer.hashicorp.com/terraform/tutorials/state/resource-drift)*

**O1-Q11** `[multi(3)]`
Which of the following are recognised benefits of adopting Infrastructure as Code? (**Select THREE**)
- A. Reduced risk of human error through repeatable automation.
- B. Guaranteed zero downtime for every application deployment.
- C. Faster, more consistent provisioning across environments.
- D. Automatic generation of application business logic.
- E. Auditability and collaboration through version control.
- F. Elimination of network latency between cloud regions.

*Source: [Introduction to Infrastructure as Code](https://developer.hashicorp.com/terraform/tutorials/aws-get-started/infrastructure-as-code)*

**O1-Q12** `[multi(2) | compare]`
Which two statements accurately describe an immutable infrastructure practice? (**Select TWO**)
- A. Logging into running servers over SSH to patch software in place.
- B. Replacing a server with a freshly built instance whenever a configuration change is required.
- C. Treating deployed server images as read-only so environments stay consistent and reproducible.
- D. Relying on manual console tweaks to keep production servers up to date.
- E. Preventing Terraform from ever performing in-place updates on any attribute.

*Source: [What is Terraform? (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x)*

**O1-Q13** `[multi(2) | command]`
Which two actions are performed by `terraform init`? (**Select TWO**)
- A. Generating an execution plan against live cloud resources.
- B. Downloading and installing required provider plugins.
- C. Initializing the configured state backend.
- D. Applying changes to reach the desired infrastructure state.
- E. Destroying orphaned resources found during refresh.

*Source: [Command: init (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/init)*

**O1-Q14** `[multi(3)]`
Terraform's provider ecosystem supports a wide variety of platforms. Which three of the following can Terraform manage through providers? (**Select THREE**)
- A. Cloud compute instances (such as AWS EC2 or Azure VMs).
- B. Monitoring dashboards and alert rules (such as Datadog monitors).
- C. DNS records (such as Cloudflare or Route 53).
- D. Physical cabling inside a colocation cage that has no API.
- E. Compiling a developer's local C++ binary without any external provider or API.

*Source: [Terraform Use Cases (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x/use-cases)*

**O1-Q15** `[multi(3) | command]`
Which three actions can appear in a Terraform execution plan? (**Select THREE**)
- A. Create a resource present in configuration but absent from state.
- B. Update attributes in place on an existing managed resource.
- C. Destroy and recreate (replace) a resource whose changed attribute cannot be updated in place.
- D. Automatically roll back the previous `apply` run to an earlier Git commit.
- E. Automatically edit your `.tf` source files to match manual console changes.

*Source: [Command: plan (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/plan)*

**O1-Q16** `[single | compare]`
How do Terraform and configuration management tools such as Ansible relate in practice?
- A. They are mutually exclusive; a team cannot use both on the same project.
- B. Terraform focuses primarily on provisioning infrastructure lifecycles and configuration management tools focus primarily on in-guest software configuration, though their capabilities overlap and teams often combine them.
- C. Terraform can only run inside an Ansible playbook.
- D. Ansible is declarative only, whereas Terraform is strictly imperative.

*Source: [What is Terraform? (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x)*

**O1-Q17** `[single | scenario]`
A bank runs core workloads on on-premises VMware vSphere clusters and runs customer-facing web services on AWS, managing both through Terraform. What deployment pattern is this?
- A. Single-cloud deployment
- B. Hybrid cloud deployment
- C. Serverless-only deployment
- D. Local-only deployment

*Source: [Terraform Use Cases (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x/use-cases)*

**O1-Q18** `[true-false]`
Because Terraform maintains a state file, the state file is always an up-to-date source of truth even if someone modifies resources directly in the cloud console.
- A. True
- B. False

*Source: [Purpose of Terraform State (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/state/purpose)*

**O1-Q19** `[single | scenario]`
An engineer notices that running `terraform plan` twice in a row with no code edits still proposes a change every time. Which factor can break idempotency in this way?
- A. Using `required_version = ">= 1.12.0"` in the `terraform` block.
- B. Using a non-deterministic function like `timestamp()` inside a managed resource argument.
- C. Storing `.tf` files in a Git repository.
- D. Running `terraform fmt` before `terraform plan`.

*Source: [Built-in Functions: timestamp (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/functions/timestamp)*

**O1-Q20** `[single | compare]`
Which statement about Terraform and mutable vs. immutable infrastructure is accurate?
- A. Terraform forces every single change to destroy and recreate the resource.
- B. Terraform never replaces resources; it only edits them in place.
- C. Terraform supports both in-place updates and resource replacement depending on what the provider resource and configuration require.
- D. Immutable infrastructure is only possible with shell scripts, not Terraform.

*Source: [What is Terraform? (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x)*

**O1-Q21** `[single | scenario]`
What does "configuration drift" mean in Terraform?
- A. Formatting inconsistencies such as uneven indentation in `.tf` files.
- B. A mismatch between real-world infrastructure and what Terraform's configuration and state expect, usually caused by out-of-band changes.
- C. Upgrading the Terraform CLI from version 1.11 to version 1.12.
- D. Moving a `.tf` file from one Git branch to another.

*Source: [Manage Resource Drift](https://developer.hashicorp.com/terraform/tutorials/state/resource-drift)*

**O1-Q22** `[single | command]`
You run `terraform show -json > output.json` in an initialized working directory without passing a plan file path. What is written to `output.json`?
- A. A JSON log of the last five `terraform apply` runs.
- B. A JSON representation of the current Terraform state.
- C. A JSON schema of all provider versions in the Terraform Registry.
- D. A JSON diff comparing your local branch to `main`.

*Source: [Command: show (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/show)*

**O1-Q23** `[multi(2) | scenario]`
A compliance auditor asks how adopting IaC with Terraform improves governance compared to manual console changes. Which two answers are accurate? (**Select TWO**)
- A. Infrastructure changes can be peer-reviewed in pull requests before being applied.
- B. Policy-as-Code tools (such as Sentinel or OPA) can check execution plans automatically before apply.
- C. Terraform automatically encrypts all local state files with hardware security modules by default.
- D. Terraform blocks anyone with cloud console credentials from logging into AWS or Azure.

*Source: [Why Terraform? (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x)*

**O1-Q24** `[single | compare]`
A team wants to migrate an AWS Terraform configuration to Google Cloud Platform (GCP). What should they expect?
- A. They can run the exact same `aws_instance` resource blocks unchanged against GCP.
- B. They keep the same Terraform language and `init`/`plan`/`apply` workflow, but must write GCP-specific provider and resource blocks.
- C. They must install a separate `terraform-gcp` binary.
- D. Terraform automatically rewrites all `aws_*` blocks into `google_*` blocks during `terraform init`.

*Source: [Terraform Use Cases (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x/use-cases)*

**O1-Q25** `[true-false]`
Terraform can only manage public cloud providers like AWS, Azure, and Google Cloud; it cannot manage on-premises infrastructure or local resources.
- A. True
- B. False

*Source: [Providers Overview (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x/providers)*

<details>
<summary>Show answers</summary>

### Objective 1 Answer Key

**O1-Q01: B (False)**
- **Why it's correct:** Terraform's HCL is **declarative**, meaning you describe the finished infrastructure you want and Terraform figures out the steps and order on its own.
- **Why A is wrong:** A procedural language (like a Bash script) makes you write every step in exact order yourself.
- **Exam insight:** Whenever an option describes HCL as "procedural" or "imperative", rule it out immediately.

**O1-Q02: A (True)**
- **Why it's correct:** Because IaC files are plain text, you can store them in Git to see who made every change, require teammate reviews through pull requests, and restore earlier versions if something breaks.
- **Why B is wrong:** Version control is one of the biggest reasons teams move away from manual web-console clicks.

**O1-Q03: B (False)**
- **Why it's correct:** You run the exact same commands (`terraform init`, `plan`, `apply`, `destroy`) whether you are working with AWS, Azure, Google Cloud, or local files.
- **Why A is wrong:** Provider plugins translate your HCL into each vendor's API behind the scenes, so Terraform never needs cloud-specific CLI subcommands.

**O1-Q04: B (False)**
- **Why it's correct:** Idempotency means running `terraform apply` repeatedly with the same unchanged code keeps the same single set of resources in place, rather than creating extra copies.
- **Why A is wrong:** Creating 10 duplicate sets on 10 runs is what happens with an unguarded script, which is the exact problem idempotency avoids.
- **Memory aid:** *Idempotent = same code, same end result, no accidental clones.*

**O1-Q05: A (True)**
- **Why it's correct:** IaC replaces clicking through web consoles (ClickOps) with plain-text definition files that humans can read and tools like Terraform can execute repeatably.
- **Why B is wrong:** Describing infrastructure in text files is the core definition of IaC.

**O1-Q06: C**
- **Why it's correct:** `terraform plan` is a safe dry run. It compares your `.tf` files with what currently exists and prints a preview of what Terraform intends to create, modify, or delete.
- **Why the others are wrong:**
  - **A.** Creating or changing real infrastructure only happens when you run `terraform apply`.
  - **B.** Local `terraform plan` does not calculate cloud bills (cost estimation is a separate HCP Terraform feature).
  - **D.** Formatting `.tf` files is the job of `terraform fmt`, not `plan`.

**O1-Q07: C**
- **Why it's correct:** Terraform Core talks to downloadable plugins called **providers**. Each provider knows how to speak to one platform's API (such as AWS, Azure, or Datadog).
- **Why the others are wrong:**
  - **A.** Cloud vendors each have their own distinct APIs; there is no universal cloud API standard.
  - **B.** Providers are separate executable plugins downloaded during `init`, not shell scripts bundled inside Terraform Core.
  - **D.** HCP Terraform is optional; Terraform runs directly from your own machine without a hosted proxy.

**O1-Q08: B**
- **Why it's correct:** Managing completely different kinds of services (cloud servers, monitoring dashboards, and GitHub settings) with one consistent workflow is what Terraform calls a **service-agnostic workflow**.
- **Why the others are wrong:**
  - **A.** Policy as Code checks compliance rules before applying changes.
  - **C.** Configuration management configures software inside an already-running server.
  - **D.** Hybrid cloud specifically means combining on-premises infrastructure with a public cloud.

**O1-Q09: B**
- **Why it's correct:** With a declarative language, you state what the finished infrastructure should look like and let Terraform work out the safe order of steps, which avoids many scripting bugs.
- **Why the others are wrong:**
  - **A.** Speed depends on the cloud provider's API, not whether you wrote HCL or Bash.
  - **C.** Bash scripts can call cloud APIs using CLIs or `curl`.
  - **D.** Terraform still needs a state file to remember which real-world resources it created.

**O1-Q10: B**
- **Why it's correct:** Before applying, Terraform checks the real cloud (refresh), sees the firewall rule is missing even though your `.tf` file still asks for it, and proposes to recreate it.
- **Why the others are wrong:**
  - **A.** A manual deletion causes drift, not a corrupted state file.
  - **C.** Because refresh queries the real cloud by default, Terraform notices the missing rule even though your code did not change.
  - **D.** Terraform never edits your `.tf` source files for you.

**O1-Q11: A, C, E**
- **Why it's correct:** Automation cuts down manual typos (A), lets you spin up matching environments quickly (C), and gives you full history and code reviews in Git (E).
- **Why the others are wrong:**
  - **B.** IaC makes deployments safer, but it cannot guarantee zero downtime for every app change.
  - **D.** IaC manages servers and networks, not your application's programming code.
  - **F.** Network latency depends on physical distance and network design, not IaC.

**O1-Q12: B, C**
- **Why it's correct:** In an immutable practice, you replace a server with a newly built one when changes are needed (B) and treat live server images as read-only so servers stay identical and predictable (C).
- **Why the others are wrong:**
  - **A & D.** Logging in over SSH or clicking console tweaks on live servers is the **mutable** approach.
  - **E.** Terraform does update attributes in place whenever the cloud provider supports it; immutability is an operational practice, not a hard block on in-place edits.

**O1-Q13: B, C**
- **Why it's correct:** `terraform init` prepares your folder by downloading required provider plugins (B) and setting up the state backend (C).
- **Why the others are wrong:**
  - **A.** Generating a preview plan is what `terraform plan` does.
  - **D & E.** Creating or destroying real infrastructure happens during `terraform apply` (or `destroy`).

**O1-Q14: A, B, C**
- **Why it's correct:** Because providers exist for almost any API-driven service, Terraform can manage cloud servers (A), monitoring rules like Datadog (B), and DNS records like Cloudflare or Route 53 (C).
- **Why the others are wrong:**
  - **D.** If physical hardware has no software API, a provider plugin cannot plug in cables for you.
  - **E.** Terraform orchestrates infrastructure through providers; it is not a local C++ build compiler.

**O1-Q15: A, B, C**
- **Why it's correct:** A plan can propose creating missing resources (`+`, A), updating attributes in place (`~`, B), or destroying and recreating resources that cannot be edited in place (`-/+`, C).
- **Why the others are wrong:**
  - **D.** Terraform has no automatic rollback feature to undo a previous apply.
  - **E.** Terraform never rewrites your `.tf` files to match manual console edits.

**O1-Q16: B**
- **Why it's correct:** Terraform shines at creating and managing infrastructure (networks, servers, databases), while Ansible shines at configuring software inside servers. Their features overlap, and many teams use both together.
- **Why the others are wrong:**
  - **A.** They complement each other and are frequently paired in real projects.
  - **C.** Terraform is a standalone tool and does not need Ansible.
  - **D.** Terraform is declarative, not imperative.

**O1-Q17: B**
- **Why it's correct:** Combining private on-premises servers (VMware vSphere) with a public cloud (AWS) is the exact definition of a **hybrid cloud**.
- **Why the others are wrong:**
  - **A.** Using both on-premises infrastructure and AWS spans two environments, not a single cloud.
  - **C & D.** Neither serverless-only nor local-only describes VMware clusters plus AWS web services.

**O1-Q18: B (False)**
- **Why it's correct:** The state file is Terraform's recorded snapshot from its last run. If someone edits a server in the cloud console afterward, state is out of date until Terraform refreshes against the real cloud.
- **Why A is wrong:** Real infrastructure can always change outside Terraform, which is why drift exists.

**O1-Q19: B**
- **Why it's correct:** `timestamp()` returns the current date and time on every run, so putting it in a resource argument makes Terraform see a brand-new value every single time you run `plan`.
- **Why the others are wrong:**
  - **A, C, D.** Pinning Terraform versions, storing files in Git, and running `terraform fmt` never change your resource values between runs.

**O1-Q20: C**
- **Why it's correct:** Terraform is flexible: it updates attributes in place when the cloud API allows it (like renaming a tag) and replaces the resource when an edit requires rebuilding (like changing a VM's base OS image).
- **Why the others are wrong:**
  - **A & B.** Both are false absolutes; Terraform can do either depending on the resource and change.
  - **D.** Terraform is one of the most common tools used to implement immutable infrastructure.

**O1-Q21: B**
- **Why it's correct:** Drift happens whenever real infrastructure stops matching your Terraform code and state, usually because someone edited or deleted something manually in the cloud console.
- **Why the others are wrong:**
  - **A.** Indentation mistakes are formatting issues caught by `terraform fmt`.
  - **C & D.** Upgrading the CLI or switching Git branches is not infrastructure drift.

**O1-Q22: B**
- **Why it's correct:** When you run `terraform show -json` with no file name after it, Terraform prints your **current state** as JSON.
- **Why the others are wrong:**
  - **A.** It does not keep a log of your last five applies.
  - **C.** It reads your local/configured state, not Registry provider schemas.
  - **D.** It does not compare Git branches (that is `git diff`).

**O1-Q23: A, B**
- **Why it's correct:** Keeping `.tf` files in Git lets teammates review every change in a pull request before it goes live (A), and Policy-as-Code tools like Sentinel or OPA can automatically block unsafe plans (B).
- **Why the others are wrong:**
  - **C.** Local `terraform.tfstate` is plain-text JSON, not encrypted by default.
  - **D.** Terraform cannot block users from logging into AWS or Azure consoles; cloud IAM permissions control that.

**O1-Q24: B**
- **Why it's correct:** You keep the same HCL language and `init` -> `plan` -> `apply` workflow, but each cloud has its own provider and resource types (for example `google_compute_instance` instead of `aws_instance`).
- **Why the others are wrong:**
  - **A.** `aws_instance` only works with AWS.
  - **C.** One `terraform` CLI binary works across all providers.
  - **D.** `terraform init` downloads plugins; it cannot automatically translate AWS code into GCP code.
- **Exam insight:** Remember the motto: *"One workflow, provider-specific resources."*

**O1-Q25: B (False)**
- **Why it's correct:** Terraform can manage on-premises platforms (like VMware or OpenStack), SaaS tools (like GitHub or Datadog), and local resources (`hashicorp/local`, `hashicorp/random`), not just public clouds.
- **Why A is wrong:** Public clouds are only one slice of Terraform's provider ecosystem.

</details>

---

## Quick Revision Summary

- **IaC (1a):** Manage infrastructure through versioned, human-readable text files instead of ClickOps.
- **Declarative HCL (1a/1b):** Describe *what* you want; Terraform computes *how* via a dependency graph.
- **IaC advantages (1b):** Speed, repeatability, environment parity, Git auditability, PR reviews, dry-run safety (`plan`), reusability (modules), and policy automation.
- **Idempotency (1b):** Repeated runs converge to the same end state, though drift, `timestamp()`, and imperative provisioners can break it.
- **Provisioning vs. config management (1b):** Overlapping roles; Terraform excels at infrastructure lifecycle while Ansible/Chef/Puppet focus on in-guest software. Mutable vs. immutable are practices, and Terraform supports both.
- **State vs. reality (1b):** Configuration = intent, real infrastructure = reality, state = Terraform's recorded mapping and cache. Out-of-band changes create **drift**.
- **Multi-cloud, hybrid, service-agnostic (1c):** One workflow (`init` -> `plan` -> `apply`) across many providers, using provider-specific resource types.

---

## Official References

- [What is Terraform? (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x)
- [Terraform Use Cases (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x/use-cases)
- [Core Terraform Workflow (v1.12.x)](https://developer.hashicorp.com/terraform/intro/v1.12.x/core-workflow)
- [Introduction to Infrastructure as Code](https://developer.hashicorp.com/terraform/tutorials/aws-get-started/infrastructure-as-code)
- [Command: show (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/commands/show)
- [Exam Content List: Terraform Associate (004)](https://developer.hashicorp.com/terraform/tutorials/certification-004/associate-review-004)

---

You just went from clicking buttons in cloud dashboards to writing declarative code and dropping words like *idempotency* in conversation. ClickOps had a good run, but you are officially moving on.

Hit under 70% on the quiz (fewer than 18 out of 25)? Totally fine. Step away for ten minutes, re-run `examples/01-iac-local-file/`, and give the scenarios one more skim. It took me two passes just to keep idempotency and immutability straight, and it clicks fast once you see it twice.

Next up: [Objective 2: Terraform fundamentals](./02-Terraform-fundamentals.md)
