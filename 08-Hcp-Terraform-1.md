[← README](./README.md) | [← Previous: Objective 7](./07-Maintain-infrastructure-with-terraform.md) | [Next: Exam Cheat Sheet →](./09-Terraform-Exam-Cheat-Sheet.md)

# Objective 8: HCP Terraform

You have reached the final objective of the Terraform Associate (004) blueprint! Everything in Objectives 1 through 7 focused on Terraform CLI on your own laptop or CI server. **HCP Terraform** (formerly Terraform Cloud) takes those exact same skills and wraps them in a managed collaboration, governance, and automation platform built by HashiCorp.

Think of it this way: running Terraform CLI with a DIY S3 bucket and a handful of shell scripts is like cooking in a home kitchen. It works great for one or two cooks, until twenty people try to use the stove at once without a head chef, food-safety checks, or a shared pantry. HCP Terraform gives your whole engineering organization that shared commercial kitchen out of the box: encrypted state, automatic locking, remote execution, policy guardrails, private registries, and continuous health checks.

Here is our roadmap for Objective 8:

- [Objective 8a: Use HCP Terraform to create infrastructure](#objective-8a-use-hcp-terraform-to-create-infrastructure)
- [Objective 8b: Describe HCP Terraform collaboration and governance features](#objective-8b-describe-hcp-terraform-collaboration-and-governance-features)
- [Objective 8c: Describe how to organize and use HCP Terraform workspaces and projects](#objective-8c-describe-how-to-organize-and-use-hcp-terraform-workspaces-and-projects)
- [Objective 8d: Configure and use HCP Terraform integration](#objective-8d-configure-and-use-hcp-terraform-integration)
- [How HashiCorp Can Test This](#how-hashicorp-can-test-this)
- [Objective 8 Quiz: HCP Terraform](#objective-8-quiz-hcp-terraform)
- [Quick Revision Summary](#quick-revision-summary)
- [Official References](#official-references)

---

## Objective 8a: Use HCP Terraform to create infrastructure

*Primary sources: [HCP Terraform Overview](https://developer.hashicorp.com/terraform/cloud-docs/overview), [Remote Operations](https://developer.hashicorp.com/terraform/cloud-docs/run/remote-operations), [CLI Configuration Credentials (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/config/config-file#environment-variable-credentials)*

### 8a.1: What HCP Terraform Provides

Instead of manually provisioning S3 buckets, IAM policies, lock files, and custom CI runners for every team, HCP Terraform (hosted at `app.terraform.io`) provides a unified SaaS platform (with Terraform Enterprise as the self-hosted edition for regulated environments):

- **Encrypted, versioned remote state & automatic locking** with full state history.
- **Managed remote execution** so `plan` and `apply` run in consistent, isolated cloud environments rather than on engineers' laptops.
- **Role-Based Access Control (RBAC)** with teams, projects, and fine-grained workspace permissions.
- **Governance & Guardrails** via Sentinel/OPA policy sets, third-party Run Tasks, and cost estimation.
- **Private Registry** for sharing internal modules and providers securely across the company.
- **Health Assessments** for scheduled drift detection and continuous validation (`check` blocks).

### 8a.2: The Three Run Workflows and Run Lifecycle

In HCP Terraform, every `plan` + optional `apply` cycle is called a **run**. There are **three official workflows** for triggering runs:

1. **VCS-driven workflow (most popular for GitOps):** Connect a workspace directly to a GitHub, GitLab, Bitbucket, or Azure DevOps repository. Opening a pull request triggers a **speculative plan** (preview only; never applies); merging to the tracked branch queues a full plan and apply run.
2. **CLI-driven workflow:** Developers keep using `terraform plan` and `terraform apply` from their local terminal, connected to HCP Terraform via a `cloud {}` block. Logs stream back to the terminal while execution happens remotely.
3. **API-driven workflow:** External CI/CD pipelines (like Jenkins or custom platforms) upload configuration versions and queue runs programmatically via the HCP Terraform REST API (`/api/v2/runs`). (You can also trigger runs manually from the **UI** by clicking *Start new run*.)

**Typical run stages:**
1. **Pending** (waiting in queue if another run holds the workspace lock)
2. **Pre-plan Run Tasks** (optional external checks on raw configuration)
3. **Planning** (Terraform generates the execution plan)
4. **Post-plan Checks** (Cost Estimation, Sentinel/OPA Policy Sets, and Post-plan Run Tasks)
5. **Awaiting Confirmation** (human approval, unless `Auto-apply` is enabled)
6. **Pre-apply Run Tasks -> Applying -> Post-apply Run Tasks -> Completed**

### 8a.3: Remote Execution vs Local Execution (and Agent Mode)

Each workspace chooses an **execution mode**:

- **Remote (default):** `plan` and `apply` execute on HashiCorp's managed workers. Enables the full feature set: Sentinel/OPA policies, Run Tasks, Cost Estimation, VCS triggers, and dynamic credentials.
- **Local:** HCP Terraform acts strictly as an encrypted remote state backend with locking, while `plan` and `apply` run on your local machine. Governance features like Policy Checks, Cost Estimation, and VCS-driven runs are **not** available in Local mode.
- **Agent:** Runs execute on self-hosted HCP Terraform Agents inside your own private network (ideal when reaching private on-premises APIs or VPC-only endpoints).

### 8a.4: Connecting and Authenticating the CLI (`cloud` Block and `TF_TOKEN_*`)

To connect a local Terraform project to HCP Terraform, add a **`cloud {}` block** inside `terraform {}` (remember from Objective 6: `cloud` and `backend` are **mutually exclusive**):

*HCP Terraform snippet (`🧪 syntax-only` | Service: HCP Terraform at `app.terraform.io` | Auth: `terraform login` or `TF_TOKEN_app_terraform_io` | Cost: Free tier available for small teams | Cleanup: `terraform destroy` and delete workspace in UI)*

```hcl
terraform {
  required_version = ">= 1.12.0"

  cloud {
    organization = "my-company"

    workspaces {
      # Choose EITHER a single workspace `name` OR `tags` (never both)
      name = "my-app-prod"
      # tags = ["app:web", "env:prod"]
    }
  }
}
```

**Authenticating the Terraform CLI to HCP Terraform (Exam Critical!):**

1. **Interactive login (for humans):** Run `terraform login`. This opens `app.terraform.io` in your browser, generates a user API token, and saves it to `~/.terraform.d/credentials.tfrc.json` (on Linux/macOS) or `%APPDATA%\terraform.rc` (on Windows).
2. **Environment variable (for CI/CD automation, Terraform 1.2+):** Set **`TF_TOKEN_app_terraform_io`** (the general pattern is `TF_TOKEN_<hostname>` with dots replaced by underscores):
   ```bash
   export TF_TOKEN_app_terraform_io="your-hcp-api-token"
   ```
   > **Common exam trap:** Do **NOT** confuse `TF_TOKEN_app_terraform_io` with `TFE_TOKEN`! `TF_TOKEN_app_terraform_io` authenticates the **Terraform CLI** (for the `cloud {}` block and private registry). `TFE_TOKEN` is used by the **`hashicorp/tfe` provider** (when writing Terraform code that manages HCP Terraform itself) and direct REST API scripts, not by the Terraform CLI's `cloud {}` block.

### 8a.5: CLI-Driven Remote Operations Gotchas

When running CLI commands against a Remote-mode HCP Terraform workspace, remember two crucial differences from local Terraform:

- **`terraform plan` runs a remote speculative plan:** It executes on HCP Terraform's servers and streams output to your terminal, **without** locking the workspace or queuing a state-modifying apply run.
- **`terraform plan -out=tfplan` is NOT supported in Remote execution mode!** Because execution happens remotely in HCP Terraform, you cannot save a local binary plan file to pass later with `terraform apply tfplan`. Instead, `terraform apply` queues a remote run, shows you the plan in your terminal (and the HCP UI), and prompts for approval before applying that exact remote plan.

### 8a.6: Mini-Quiz: Creating Infrastructure with HCP Terraform

#### Question O8-MQ01 (`8a` | `true-false`)
True or False: When using an HCP Terraform workspace in its default Remote execution mode via the CLI-driven workflow, `terraform apply` executes locally on your laptop.

#### Question O8-MQ02 (`8a` | `single`)
Which block inside `terraform {}` connects a configuration directly to HCP Terraform for remote runs and state management?
- A. `backend "hcp"`
- B. `cloud`
- C. `cloud_backend`
- D. `tfe`

#### Question O8-MQ03 (`8a` | `multi(3)`)
Which THREE actions can initiate a state-modifying run in an HCP Terraform workspace? (Select THREE)
- A. Merging a commit to the tracked branch of a VCS-linked repository
- B. Running `terraform plan` locally against a Remote-mode workspace
- C. Clicking "Start new run" in the HCP Terraform UI
- D. Running `terraform apply` locally with a `cloud` block configured
- E. Editing a local `.tf` file without committing or running `terraform apply`

<details>
<summary>Show Answers (8a Mini-Quiz)</summary>

- **O8-MQ01: False**
  - **Explanation:** In default Remote execution mode, `terraform apply` uploads your configuration and executes the plan and apply remotely on HCP Terraform's infrastructure while streaming logs back to your terminal.
  - **Source:** [Remote Operations](https://developer.hashicorp.com/terraform/cloud-docs/run/remote-operations)

- **O8-MQ02: B (`cloud`)**
  - **Explanation:** The `cloud {}` block is the modern, dedicated block for connecting to HCP Terraform (mutually exclusive with `backend`). The older `backend "remote"` still exists for backward compatibility, but `backend "hcp"`, `cloud_backend`, and `tfe` are not valid blocks for connecting Terraform CLI.
  - **Source:** [HCP Terraform CLI Integration (`cloud` block)](https://developer.hashicorp.com/terraform/cli/v1.12.x/cloud/settings)

- **O8-MQ03: A, C, D**
  - **Explanation:** Merging to a VCS-linked branch (**A**), clicking "Start new run" in the UI (**C**), and running `terraform apply` via CLI (**D**) all queue runs (as does the Runs API!). Running `terraform plan` (**B**) only creates a non-locking speculative plan, and saving a local file without pushing or applying (**E**) does nothing in HCP Terraform.
  - **Source:** [Runs in HCP Terraform](https://developer.hashicorp.com/terraform/cloud-docs/run)

</details>

---

## Objective 8b: Describe HCP Terraform collaboration and governance features

*Primary sources: [Teams & RBAC](https://developer.hashicorp.com/terraform/cloud-docs/users-teams-organizations/teams), [Policy Enforcement (Sentinel & OPA)](https://developer.hashicorp.com/terraform/cloud-docs/policy-enforcement), [Run Tasks](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/settings/run-tasks), [Cost Estimation](https://developer.hashicorp.com/terraform/cloud-docs/cost-estimation), [Private Registry](https://developer.hashicorp.com/terraform/cloud-docs/registry), [Explorer](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/explorer)*

### 8b.1: Teams and Role-Based Access Control (RBAC)

In HCP Terraform, permissions are assigned to **teams**, not scattered across individual users. **Permissions are additive (the union of all teams a user belongs to):** if Maria is in a `developers` team with `Read` access and an `oncall` team with `Write` access on a workspace, she effectively gets `Write`.

Permissions cascade cleanly down the three-tier hierarchy:
- **Organization level:** e.g., `Manage all projects`, `Manage all workspaces`, `Manage policies`, `View all workspaces`.
- **Project level:** `Admin`, `Maintain` (create/manage workspaces in the project), `Write` (queue plans and applies), `Read`. Project permissions automatically cascade to every workspace inside that project.
- **Workspace level:** `Admin`, `Write`, `Plan`, `Read` (plus custom granular permissions).

### 8b.2: Policy as Code (Sentinel and OPA)

Before HCP Terraform applies a plan, **Policy Sets** automatically inspect the planned changes for security, compliance, or tagging rules (for example, *"no S3 buckets with public access"* or *"every EC2 instance must have an `Environment` tag"*).

HCP Terraform supports two policy frameworks (you pick one per policy set):
- **Sentinel:** HashiCorp's embedded Policy as Code language.
- **OPA (Open Policy Agent):** Open-source CNCF standard using the **Rego** language.

**Three enforcement levels (memorize for the exam!):**

| Enforcement Level | Behaviour When a Policy Fails |
|---|---|
| **`hard-mandatory`** | **Hard stop.** The run halts immediately and **cannot** be overridden. |
| **`soft-mandatory`** | **Blocked unless overridden.** The run halts, but a user with policy-override permissions can review and explicitly override it to proceed. |
| **`advisory`** | **Warning only.** Displays a warning in the run log and allows the run to proceed automatically. |

Policy sets can be scoped **globally** (every workspace in the organization), to specific **projects**, or to specific **workspaces**.

### 8b.3: Run Tasks (Third-Party Integrations)

**Run Tasks** let you hook external third-party tools (such as Snyk, Datadog, Infracost, Bridgecrew, or custom internal webhook services, which receive automatic HTTP notifications during a run) directly into specific checkpoints of a workspace's run lifecycle!

- **Four supported run stages:**
  1. **`pre-plan`** (inspects raw configuration before planning starts)
  2. **`post-plan`** (inspects the execution plan before approval; most common for security/cost scanners)
  3. **`pre-apply`** (final check right before applying an approved plan)
  4. **`post-apply`** (post-deployment verification, auditing, or notifications)
- **Two enforcement levels:**
  - **`mandatory`:** A failure (or timeout/error) halts the run completely.
  - **`advisory`:** Displays a warning in the UI without blocking the run.

*(Notice the crisp contrast: Policy Sets have **3** levels [`hard-mandatory`, `soft-mandatory`, `advisory`], whereas Run Tasks have **2** levels [`mandatory`, `advisory`]!)*

### 8b.4: Cost Estimation, Private Registry, Explorer, Change Requests, and Notifications

- **Cost Estimation:** Automatically calculates estimated monthly cloud spend and delta changes between `plan` and `apply` (for supported AWS, Azure, and GCP resources) before anyone clicks Confirm. You can even write Sentinel/OPA policies against the cost estimate (e.g., block plans adding >$500/month)!
- **Private Registry:** Hosts private internal modules (`app.terraform.io/<org>/<name>/<provider>`) and private providers, published directly from tagged VCS repos (e.g., `v1.0.0`) with auto-generated input/output documentation and no-code module provisioning.
- **Explorer:** Organization-wide search and reporting across all workspaces, Terraform versions, provider versions, modules, and drift status (e.g., *"Show me every workspace still running Terraform 1.5 or currently drifted"*).
- **Change Requests:** Lightweight action-item tickets attached directly to a workspace (for tracking upgrades or security cleanups).
- **Notifications:** Push run events (started, needs confirmation, applied, errored, drift detected) to Slack, Microsoft Teams, email, or custom webhooks.

### 8b.5: Mini-Quiz: Collaboration and Governance

#### Question O8-MQ04 (`8b` | `true-false`)
True or False: In HCP Terraform, a user belonging to multiple teams receives the additive union of permissions across all of their teams.

#### Question O8-MQ05 (`8b` | `single`)
Which Sentinel or OPA policy enforcement level blocks a run from applying unless an authorized user explicitly overrides the failure?
- A. `advisory`
- B. `hard-mandatory`
- C. `soft-mandatory`
- D. `warning`

#### Question O8-MQ06 (`8b` | `multi(4)`)
Which FOUR features are collaboration and governance capabilities provided by HCP Terraform? (Select FOUR)
- A. Teams and Role-Based Access Control (RBAC)
- B. Policy as Code enforcement with Sentinel or OPA
- C. Automatic Java/Python application source code generation
- D. Change requests on workspaces
- E. Private module and provider registry

<details>
<summary>Show Answers (8b Mini-Quiz)</summary>

- **O8-MQ04: True**
  - **Explanation:** Team permissions in HCP Terraform are additive, meaning a user gets the highest combined access granted by any team they belong to.
  - **Source:** [Teams and Permissions](https://developer.hashicorp.com/terraform/cloud-docs/users-teams-organizations/teams)

- **O8-MQ05: C (`soft-mandatory`)**
  - **Explanation:** `soft-mandatory` pauses the run on failure and requires an explicit override from an authorized user to continue. `hard-mandatory` (**B**) cannot be overridden at all, `advisory` (**A**) warns without blocking, and `warning` (**D**) is not a valid level.
  - **Source:** [Policy Enforcement](https://developer.hashicorp.com/terraform/cloud-docs/policy-enforcement)

- **O8-MQ06: A, B, D, E**
  - **Explanation:** HCP Terraform provides Teams/RBAC (**A**), Sentinel/OPA policy enforcement (**B**), Workspace Change Requests (**D**), and a Private Registry (**E**). It manages infrastructure, not application source code (**C**).
  - **Source:** [HCP Terraform Overview](https://developer.hashicorp.com/terraform/cloud-docs/overview)

</details>

---

## Objective 8c: Describe how to organize and use HCP Terraform workspaces and projects

*Primary sources: [Workspaces](https://developer.hashicorp.com/terraform/cloud-docs/workspaces), [Projects](https://developer.hashicorp.com/terraform/cloud-docs/projects), [Variables & Precedence](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/variables), [Run Triggers](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/settings/run-triggers), [Health Assessments](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/health)*

### 8c.1: Hierarchy: Organizations > Projects > Workspaces

HCP Terraform organizes your infrastructure in a clean three-level tree:

1. **Organization:** The top-level tenant for your company (holds users, teams, billing, global variable sets, private registry, and projects).
2. **Projects:** Logical folders inside an organization that group related workspaces (for example, `platform-network`, `payments-prod`, `sandbox`). Every organization has a **Default Project**, and every workspace belongs to exactly one project. Assigning team permissions or a variable set to a project automatically applies it to **all current and future workspaces** in that project.
3. **Workspaces:** The core operational unit holding its own configuration version, encrypted state history, variables, run history, Terraform version pin, and execution settings.

### 8c.2: CLI Workspaces vs HCP Terraform Workspaces

This is one of the **14 mandatory comparisons** across the guide and a classic exam trap:

| Dimension | Terraform CLI Workspaces (`terraform workspace`) | HCP Terraform Workspaces |
|---|---|---|
| **What it actually is** | Multiple named **state files** sharing the **same** local working directory and `.tf` config | Fully **independent** environments (comparable to separate working directories/stacks) |
| **Configuration files** | Shared across all CLI workspaces in the folder | Each workspace can connect to its own VCS repo, branch, and working directory |
| **Variables & secrets** | Shared `.tfvars` / CLI flags unless you manually select different files per workspace | Dedicated per-workspace variables + inherited global/project/workspace Variable Sets |
| **Access control (RBAC)** | None built into CLI (everyone with backend access sees every CLI workspace) | Granular per-workspace and per-project RBAC teams |
| **Run history, policies & drift** | None built in | Full run audit log, Sentinel/OPA policies, Run Tasks, Health Assessments |
| **Best use case** | Testing temporary feature-branch copies of one small config | Production multi-environment and multi-team infrastructure isolation |

### 8c.3: Variable Sets and Exact HCP Terraform Variable Precedence

**Variable Sets** let you define reusable Terraform variables and environment variables (like common tags or OIDC role settings) once and attach them at three scopes: **Global** (entire organization), **Project-scoped** (one or more projects), or **Workspace-scoped** (specific workspaces). Both **organizations** and **projects** can own variable sets, and ownership directly affects precedence!

A variable set can also be flagged as a **Priority Variable Set** (`priority = true`) when platform security admins need to enforce values that workspaces and CLI flags cannot override. Notice the key exam rule: **Priority sets enforce top-down** (global and organization-owned beat project-owned), whereas **non-priority sets resolve bottom-up** (more specific and project-owned beat organization-owned and global)!

**Official Variable Precedence in HCP Terraform (Highest -> Lowest):**

1. **Priority global variable sets** *(highest precedence of all)*
2. **Priority project-scoped variable set (organization-owned)**
3. **Priority workspace-scoped variable set (organization-owned)**
4. **Priority project-scoped variable set (project-owned)**
5. **Priority workspace-scoped variable set (project-owned)**
6. **Command-line argument variables** (`-var` or `-var-file` in CLI-driven runs)
7. **Local `TF_VAR_*` environment variables** (in CLI-driven runs; overwrites workspace-specific, non-priority variable sets, and `.auto.tfvars`)
8. **Workspace-specific variables** (defined directly on the workspace in HCP Terraform)
9. **Workspace-scoped variable set (project-owned)** *(non-priority)*
10. **Project-scoped variable set (project-owned)** *(non-priority)*
11. **Workspace-scoped variable set (organization-owned)** *(non-priority)*
12. **Project-scoped variable set (organization-owned)** *(non-priority)*
13. **Global variable sets** *(non-priority)*
14. **`*.auto.tfvars` files**
15. **`terraform.tfvars` file** *(followed by `default` inside the `variable {}` block)*

> **Two subtle precedence traps to remember:**
> - **Lexical tie-breaking:** When two variable sets at the exact same scope and ownership level define the same key, HCP Terraform picks the set whose name comes first in UTF-8 lexical (alphabetical) order (for example, `A_Variable_Set` beats `B_Variable_Set`), regardless of which was edited more recently.
> - **CLI-driven vs VCS/UI runs for `TF_VAR_*`:** In **CLI-driven** workflows, your local `TF_VAR_*` environment variables are sent as run variables (level 7). In **VCS-driven** or **UI-triggered** runs, no laptop shell is involved, so `TF_VAR_*` must be configured as **Environment Variables** inside the HCP Terraform workspace or a Variable Set.

### 8c.4: Run Triggers and Health Assessments

- **Run Triggers:** Connect an upstream "source" workspace (e.g., `networking-prod`) to a downstream workspace (e.g., `app-prod`). Whenever `networking-prod` completes a **successful `apply`** (never just a `plan`!), HCP Terraform automatically queues a run in `app-prod`. Configured in the UI or via API/TFE provider (not inside ordinary resource HCL).
- **Health Assessments:** Automated background checks (scheduled every 24 hours by default, or triggered on demand) that perform two checks without modifying infrastructure:
  1. **Drift Detection:** Compares real cloud state against the workspace's state file and alerts if anything drifted.
  2. **Continuous Validation:** Periodically re-evaluates your Terraform `check` blocks (from Objective 4g!) and custom conditions to verify ongoing compliance.

### 8c.5: Mini-Quiz: Workspaces and Projects

#### Question O8-MQ07 (`8c` | `true-false`)
True or False: HCP Terraform workspaces function identically to Terraform CLI workspaces created with `terraform workspace new`.

#### Question O8-MQ08 (`8c` | `single`)
What is the broadest scope to which an HCP Terraform variable set can be applied?
- A. A single workspace
- B. A single project
- C. Globally across the entire organization
- D. A single Terraform run only

#### Question O8-MQ09 (`8c` | `multi(2)`)
Which TWO HCP Terraform features help teams organize workspaces and share configuration variables across them? (Select TWO)
- A. Projects
- B. Leaf modules
- C. Variable sets
- D. Local data sources

<details>
<summary>Show Answers (8c Mini-Quiz)</summary>

- **O8-MQ07: False**
  - **Explanation:** CLI workspaces are alternate state files sharing one folder and configuration, whereas HCP Terraform workspaces are completely independent units with their own VCS repo links, variables, RBAC permissions, run histories, and Terraform versions.
  - **Source:** [Workspaces in HCP Terraform](https://developer.hashicorp.com/terraform/cloud-docs/workspaces)

- **O8-MQ08: C (Globally across the entire organization)**
  - **Explanation:** Variable sets can be scoped to specific workspaces, specific projects, or globally across every workspace in the organization.
  - **Source:** [Variable Sets](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/variables/managing-variables#variable-sets)

- **O8-MQ09: A, C**
  - **Explanation:** Projects (**A**) group workspaces for permissions and management, and Variable Sets (**C**) share Terraform and environment variables across workspaces and projects. Modules (**B**) and data sources (**D**) are HCL language constructs, not HCP Terraform workspace-organization features.
  - **Source:** [Projects Overview](https://developer.hashicorp.com/terraform/cloud-docs/projects)

</details>

---

## Objective 8d: Configure and use HCP Terraform integration

*Primary sources: [CLI Integration (`cloud` block)](https://developer.hashicorp.com/terraform/cli/v1.12.x/cloud/settings), [Dynamic Provider Credentials](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/dynamic-provider-credentials), [VCS Integrations](https://developer.hashicorp.com/terraform/cloud-docs/vcs), [OPA Policy Enforcement](https://developer.hashicorp.com/terraform/cloud-docs/policy-enforcement/opa), [Runs API](https://developer.hashicorp.com/terraform/cloud-docs/api-docs/run)*

### 8d.1: `cloud` Block Options, Environment Overrides, and Migrating State

The `cloud` block supports optional `hostname` (defaults to `app.terraform.io`; override for self-hosted Terraform Enterprise), `organization`, and `workspaces` (`name` OR `tags`). To keep your `.tf` files portable across organizations or environments without hardcoding names, omit arguments in `cloud {}` and supply them with environment variables:

| Environment Variable | Overrides in `cloud {}` |
|---|---|
| `TF_CLOUD_ORGANIZATION` | `organization` |
| `TF_CLOUD_HOSTNAME` | `hostname` |
| `TF_WORKSPACE` | Selects the specific workspace when using `tags` (or an empty `workspaces` block) |
| `TF_TOKEN_app_terraform_io` | CLI authentication token for `app.terraform.io` (Terraform 1.2+) |

**Migrating local state to HCP Terraform:**
1. Back up your local `terraform.tfstate` safely first.
2. Add the `cloud {}` block (and remove any `backend {}` block).
3. Authenticate with `terraform login` (or `TF_TOKEN_app_terraform_io`).
4. Run `terraform init` and answer `yes` when prompted to copy existing state into the HCP Terraform workspace (no manual UI state upload required!).
5. Run `terraform plan` to confirm a clean remote plan.

### 8d.2: Dynamic Provider Credentials (OIDC Workload Identity)

Storing static AWS Access Keys (`AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY`) in workspace variables means long-lived credentials sit around waiting to leak. **Dynamic Provider Credentials** replace static keys with short-lived, per-run tokens via **OIDC** (OpenID Connect, an identity protocol that lets AWS, Azure, GCP, or Vault trust signed tokens directly from HCP Terraform):

1. Configure an OIDC trust relationship in AWS IAM (or Azure/GCP/Vault) trusting `app.terraform.io`, scoped to your specific organization, project, and workspace.
2. In your HCP Terraform workspace (or variable set), configure two **Environment Variables**:
   ```text
   TFC_AWS_PROVIDER_AUTH = "true"
   TFC_AWS_RUN_ROLE_ARN  = "arn:aws:iam::123456789012:role/hcp-terraform-deploy"
   ```
3. On every run, HCP Terraform mints a signed workload identity token, AWS validates it and hands back short-lived temporary credentials, and those credentials automatically expire right after the run ends. Zero static keys stored!

### 8d.3: `.terraformignore`, Terraform Version Management, API Runs, and OPA Example

- **`.terraformignore`:** Placed in your configuration root using `.gitignore`-style syntax so CLI-driven remote runs skip uploading huge or sensitive local files (like `.git/`, `*.tfstate`, or local build artifacts).
- **Managing Terraform Versions in HCP Terraform:** Each workspace pins its own **Terraform Version** in Workspace Settings (for example, `1.12.x`). Teams upgrade safely by cloning or testing a `dev` workspace on the new Terraform version first before bumping `prod` workspaces, without needing every developer to reinstall local binaries simultaneously.
- **API-Driven Runs:** Automate runs from external pipelines via `POST https://app.terraform.io/api/v2/runs` with `Authorization: Bearer <API_TOKEN>` and `Content-Type: application/vnd.api+json`.
- **OPA (Rego) Policy Example (`🧪 syntax-only`):** In HCP Terraform, OPA receives the Terraform JSON execution plan under **`input.plan`** (with `input.plan.resource_changes`, NOT `input.planned_changes`!). Here is a valid Rego policy requiring every created or updated `aws_instance` to include an `Environment` tag:

```rego
package terraform.policies

import future.keywords.in
import input.plan

deny[msg] {
  resource := plan.resource_changes[_]
  resource.type == "aws_instance"
  resource.mode == "managed"
  action := resource.change.actions[_]
  action in ["create", "update"]
  not resource.change.after.tags.Environment

  msg := sprintf("EC2 instance %s must define an 'Environment' tag.", [resource.address])
}
```

### 8d.4: Mini-Quiz: Configuring HCP Terraform Integration

#### Question O8-MQ10 (`8d` | `true-false`)
True or False: A `cloud {}` block and a `backend "s3" {}` block can coexist inside the same `terraform {}` block so state is synced to both places.

#### Question O8-MQ11 (`8d` | `single`)
Which environment variable overrides the `organization` setting of a `cloud {}` block?
- A. `TF_CLOUD_ORGANIZATION`
- B. `TF_ORGANIZATION`
- C. `TF_WORKSPACE`
- D. `TF_CLOUD_HOSTNAME`

#### Question O8-MQ12 (`8d` | `multi(2)`)
Which TWO items are required to authenticate the AWS provider using HCP Terraform Dynamic Provider Credentials? (Select TWO)
- A. An AWS IAM role configured with an OIDC trust policy for `app.terraform.io`
- B. Static `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY` hardcoded in `provider "aws"`
- C. Enabling dynamic AWS auth in workspace variables (`TFC_AWS_PROVIDER_AUTH = "true"` alongside `TFC_AWS_RUN_ROLE_ARN`)
- D. An external `backend "s3"` block in `main.tf`

<details>
<summary>Show Answers (8d Mini-Quiz)</summary>

- **O8-MQ10: False**
  - **Explanation:** `cloud {}` and `backend {}` are mutually exclusive; putting both in `terraform {}` causes `terraform init` to error immediately.
  - **Source:** [HCP Terraform CLI Integration](https://developer.hashicorp.com/terraform/cli/v1.12.x/cloud/settings)

- **O8-MQ11: A (`TF_CLOUD_ORGANIZATION`)**
  - **Explanation:** `TF_CLOUD_ORGANIZATION` overrides `organization`, `TF_CLOUD_HOSTNAME` (**D**) overrides `hostname`, and `TF_WORKSPACE` (**C**) selects a tagged workspace. `TF_ORGANIZATION` (**B**) does not exist.
  - **Source:** [CLI Integration Environment Variables](https://developer.hashicorp.com/terraform/cli/v1.12.x/cloud/settings#environment-variables)

- **O8-MQ12: A, C**
  - **Explanation:** Dynamic AWS credentials use an AWS IAM role trusting HCP Terraform's OIDC issuer (**A**) plus workspace environment variables `TFC_AWS_PROVIDER_AUTH` and `TFC_AWS_RUN_ROLE_ARN` (**C**). Static keys (**B**) defeat the entire purpose, and `backend "s3"` (**D**) is unrelated.
  - **Source:** [Dynamic Provider Credentials (AWS)](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/dynamic-provider-credentials/aws-configuration)

</details>

---

## How HashiCorp Can Test This

Keep these nine Objective 8 exam traps sharp:

1. **CLI auth env var = `TF_TOKEN_app_terraform_io` (NOT `TFE_TOKEN`):** `terraform login` writes `~/.terraform.d/credentials.tfrc.json`; automation uses `TF_TOKEN_app_terraform_io`. `TFE_TOKEN` is for the `tfe` provider.
2. **No `terraform plan -out=tfplan` in Remote execution mode:** Speculative `plan` runs remotely without locking or saving a local binary plan file.
3. **CLI workspaces vs HCP Terraform workspaces:** CLI = alternate state files in one directory; HCP = completely independent deployments with separate repos, variables, RBAC, and Terraform versions.
4. **Projects & additive RBAC:** Teams are additive (union of permissions), and project-level permissions + project-scoped variable sets cascade to all workspaces in that project.
5. **Variable precedence:** **Priority variable sets** beat everything (even CLI `-var`, CLI `TF_VAR_*`, and workspace-specific variables) using top-down ownership (`Global` > `Org-owned Project` > `Org-owned Workspace` > `Project-owned Project` > `Project-owned Workspace`). Below priority sets and CLI overrides, **workspace-specific variables** beat non-priority sets (which resolve bottom-up: project-owned > org-owned, workspace > project > global, with alphabetical/lexical tie-breaks), followed by `*.auto.tfvars`, `terraform.tfvars`, and `default`.
6. **Policy Sets (3 levels) vs Run Tasks (2 levels):** Sentinel/OPA use `hard-mandatory`, `soft-mandatory` (overridable), and `advisory`. Run Tasks (external third-party hooks at `pre-plan`, `post-plan`, `pre-apply`, `post-apply`) use `mandatory` and `advisory`.
7. **Run Triggers fire on successful `apply` ONLY:** Never on `plan` or failed runs.
8. **Health Assessments = Drift Detection + Continuous Validation:** Scheduled background checks (including your `check` blocks from 4g), never automatic rollback.
9. **Local execution mode on HCP Terraform:** Still uses HCP Terraform for encrypted remote state and locking, but disables remote-only governance features (Policy Checks, Cost Estimation, VCS runs).

---

## Objective 8 Quiz: HCP Terraform

*These are original certification-style practice questions aligned to Terraform 1.12 and HCP Terraform. Record your answers for all 25 questions (`O8-Q01` to `O8-Q25`) before opening the answer key.*

#### Question O8-Q01 (`8a` | `true-false`)
True or False: When you run `terraform apply` against an HCP Terraform workspace configured in its default Remote execution mode, Terraform executes the plan locally on your laptop and only uploads the resulting state file.

#### Question O8-Q02 (`8c` | `single`)
Which HCP Terraform feature lets you define reusable collections of Terraform and environment variables and apply them across multiple workspaces or projects?
- A. Variable sets
- B. Projects
- C. Policy sets
- D. Run triggers

#### Question O8-Q03 (`8a` | `multi(3)`)
Which THREE actions initiate a state-modifying run in an HCP Terraform workspace? (Select THREE)
- A. Merging a pull request into the tracked branch of a VCS-linked workspace
- B. Clicking "Start new run" in the workspace UI
- C. Running `terraform apply` from your local CLI with a `cloud` block configured
- D. Running `terraform plan` from your local CLI against a Remote-mode workspace
- E. Editing a local `.tfvars` file without running any Terraform command or pushing to Git

#### Question O8-Q04 (`8c` | `true-false`)
True or False: HCP Terraform workspaces are identical to Terraform CLI workspaces and only manage multiple state files within a single shared configuration directory.

#### Question O8-Q05 (`8b` | `single`)
You want a Sentinel or OPA policy to block any run that creates a publicly accessible storage bucket, while still allowing an authorized security administrator to explicitly override the block during an approved emergency. Which policy enforcement level should you choose?
- A. `advisory`
- B. `hard-mandatory`
- C. `soft-mandatory`
- D. `warning`

#### Question O8-Q06 (`8d` | `single`)
Which file tells the Terraform CLI to exclude specific local files and directories from being uploaded to HCP Terraform during remote execution?
- A. `.gitignore`
- B. `.terraformignore`
- C. `terraform.ignore`
- D. `cloud.exclude`

#### Question O8-Q07 (`8c` | `true-false`)
True or False: An HCP Terraform project can contain multiple workspaces, and permissions granted to a team on a project apply to all workspaces within that project.

#### Question O8-Q08 (`8b` | `multi(2)`)
Which TWO insights can teams query using HCP Terraform's Explorer? (Select TWO)
- A. Workspaces that currently have detected configuration drift
- B. Real-time stock prices of cloud providers
- C. Provider and Terraform versions used across workspaces in the organization
- D. Uncommitted local files sitting on developers' laptops

#### Question O8-Q09 (`8d` | `single`)
What is the primary security advantage of using HCP Terraform Dynamic Provider Credentials over static cloud access keys stored as workspace variables?
- A. Dynamic credentials make manual key rotation easier every 90 days.
- B. Dynamic credentials eliminate storing long-lived static cloud credentials by issuing short-lived per-run tokens via OIDC.
- C. Dynamic credentials work automatically with every provider without configuring any cloud trust policy.
- D. Dynamic credentials disable state locking during runs.

#### Question O8-Q10 (`8d` | `true-false`)
True or False: Before migrating an existing local `terraform.tfstate` file to HCP Terraform using a `cloud` block, you must manually upload the JSON file through the HCP Terraform web UI prior to running `terraform init`.

#### Question O8-Q11 (`8c` | `single`)
Workspace `app-prod` has a run trigger connected to source workspace `networking-prod`. Which event automatically queues a run in `app-prod`?
- A. A speculative `terraform plan` in `networking-prod`
- B. A successful `terraform apply` in `networking-prod`
- C. Any failed run in `networking-prod`
- D. Opening a draft pull request on `networking-prod`

#### Question O8-Q12 (`8c` | `multi(2)`)
Which TWO capabilities are part of HCP Terraform Health Assessments? (Select TWO)
- A. Drift detection
- B. Automatic resource rollback on drift
- C. Continuous validation of `check` blocks and custom conditions
- D. Cost estimation

#### Question O8-Q13 (`8a` | `true-false`)
True or False: The `cloud {}` block's `workspaces` nested block supports `tags` so one configuration can map to multiple tagged workspaces instead of a single hardcoded workspace `name`.

#### Question O8-Q14 (`8d` | `single`)
Which workspace environment variable must be set to `"true"` (or `"1"`) to enable HCP Terraform Dynamic Provider Credentials for the AWS provider?
- A. `AWS_ACCESS_KEY_ID`
- B. `TFC_AWS_PROVIDER_AUTH`
- C. `TF_TOKEN_aws_amazon_com`
- D. `AWS_DYNAMIC_CREDENTIALS`

#### Question O8-Q15 (`8a` | `true-false`)
True or False: An HCP Terraform workspace set to Local execution mode still uses HCP Terraform for encrypted remote state storage and state locking.

#### Question O8-Q16 (`8b` | `single`)
Five developers need view-only visibility into production workspaces, while two platform administrators need full control over workspace settings, variables, and applies. How should you configure RBAC in HCP Terraform?
- A. Grant both teams `Admin` on every workspace.
- B. Grant the developer team `Read` and the administrator team `Admin` on the project or workspaces.
- C. Grant both teams `Write` on every workspace.
- D. Assign individual per-user passwords to `terraform.tfstate`.

#### Question O8-Q17 (`8d` | `multi(2)`)
Which TWO statements accurately describe a `.terraformignore` file? (Select TWO)
- A. It lists file and directory patterns to exclude from upload during CLI-driven remote runs.
- B. It defines the HCP Terraform `organization` and `workspace` names.
- C. It follows `.gitignore`-style matching rules.
- D. It defines Terraform input variable values.

#### Question O8-Q18 (`8a` | `true-false`)
True or False: In HCP Terraform's CLI-driven workflow with Remote execution mode, running `terraform plan` creates a remote speculative plan that does not lock the workspace or queue a state-modifying apply run.

#### Question O8-Q19 (`8d` | `single`)
When a `cloud {}` block uses `tags` to associate a configuration with multiple workspaces, what does setting the `TF_WORKSPACE` environment variable do?
- A. It overrides the HCP Terraform `hostname`.
- B. It selects which matching workspace to target for the current CLI operation.
- C. It attaches a new tag to all workspaces in the project.
- D. It switches the workspace from Remote to Local execution mode.

#### Question O8-Q20 (`8c` | `true-false`)
True or False: A Priority Variable Set in HCP Terraform takes precedence over a workspace-specific variable with the same name.

#### Question O8-Q21 (`8a` | `command`)
A CI/CD pipeline runs Terraform CLI commands against an HCP Terraform organization at `app.terraform.io` without interactive browser login (`terraform login`). Which environment variable authenticates the Terraform CLI?
- A. `TFE_TOKEN`
- B. `TF_TOKEN_app_terraform_io`
- C. `HCP_CLI_SECRET`
- D. `TF_VAR_hcp_token`

#### Question O8-Q22 (`8a` | `troubleshoot`)
An engineer runs `terraform plan -out=tfplan` locally against an HCP Terraform workspace configured for Remote execution mode and receives an error. Why did this command fail?
- A. Saved plan files require `terraform init -upgrade` first.
- B. HCP Terraform remote operations do not support saving local binary plan files (`-out`); plans are stored and applied remotely within HCP Terraform runs.
- C. The `-out` flag is no longer supported by the Terraform CLI.
- D. Only VCS-driven workspaces support `terraform plan -out=tfplan`.

#### Question O8-Q23 (`8b` | `scenario`)
Your security team wants every HCP Terraform workspace run to send its generated execution plan to an external third-party vulnerability scanner right after `plan` finishes, blocking `apply` if critical findings are returned. Which HCP Terraform feature should you configure?
- A. Run Triggers
- B. Run Tasks configured at the `post-plan` stage with `mandatory` enforcement
- C. Change Requests
- D. Health Assessments

#### Question O8-Q24 (`8c` | `scenario`)
In HCP Terraform, the variable `instance_type` is set in three non-priority places: `"t3.micro"` in a global organization variable set, `"t3.small"` in a project-scoped variable set, and `"t3.medium"` as a workspace-specific variable. No priority variable sets or CLI `-var` flags are present. Which value does the workspace use?
- A. `"t3.micro"` (global variable set wins)
- B. `"t3.small"` (project-scoped variable set wins)
- C. `"t3.medium"` (workspace-specific variable overrides non-priority project and global variable sets)
- D. HCP Terraform fails the run with a duplicate variable conflict error.

#### Question O8-Q25 (`8d` | `scenario`)
Your organization has 40 workspaces running Terraform 1.11 in HCP Terraform and wants to test upgrading to Terraform 1.12 on a single `dev` workspace first without impacting `prod` workspaces. How do you control this?
- A. Upgrade the single global organization Terraform version, which forces all 40 workspaces to switch simultaneously.
- B. Update the **Terraform Version** setting on the individual `dev` workspace in HCP Terraform Workspace Settings and run a plan before upgrading other workspaces.
- C. Commit a `terraform_binary` file into Git for the `dev` workspace.
- D. Switch all 40 workspaces to Local execution mode permanently.

<details>
<summary>Show Answers and Explanations (Objective 8 Quiz)</summary>

- **O8-Q01: False**
  - **Explanation:** In default Remote execution mode, HCP Terraform executes BOTH `plan` and `apply` remotely on HashiCorp's servers and streams the logs back to your terminal. Only Local execution mode runs commands on your laptop.
  - **Source:** [Remote Operations](https://developer.hashicorp.com/terraform/cloud-docs/run/remote-operations)

- **O8-Q02: A (`Variable sets`)**
  - **Explanation:** Variable sets store reusable Terraform and environment variables that can be assigned globally, to projects, or to workspaces. Projects (**B**) group workspaces, policy sets (**C**) enforce compliance rules, and run triggers (**D**) chain workspace applies.
  - **Source:** [Variable Sets](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/variables/managing-variables#variable-sets)

- **O8-Q03: A, B, C**
  - **Explanation:** Merging into a VCS-linked branch (**A**), clicking "Start new run" in the UI (**B**), and running CLI `terraform apply` (**C**) all queue runs (and so does the Runs API). CLI `terraform plan` (**D**) only creates a non-locking speculative plan, and editing a local file (**E**) does nothing remotely.
  - **Source:** [Runs in HCP Terraform](https://developer.hashicorp.com/terraform/cloud-docs/run)

- **O8-Q04: False**
  - **Explanation:** CLI workspaces share one config folder and only switch state files; HCP Terraform workspaces are completely independent deployments with their own VCS links, variables, RBAC permissions, run histories, and Terraform versions.
  - **Source:** [Workspaces in HCP Terraform](https://developer.hashicorp.com/terraform/cloud-docs/workspaces)

- **O8-Q05: C (`soft-mandatory`)**
  - **Explanation:** `soft-mandatory` blocks the apply on policy failure unless an authorized user explicitly overrides it. `hard-mandatory` (**B**) never allows overrides, `advisory` (**A**) only prints a warning, and `warning` (**D**) is not a valid policy level.
  - **Source:** [Policy Enforcement](https://developer.hashicorp.com/terraform/cloud-docs/policy-enforcement)

- **O8-Q06: B (`.terraformignore`)**
  - **Explanation:** `.terraformignore` works like `.gitignore` specifically to exclude unwanted local files from the archive uploaded to HCP Terraform during CLI-driven remote runs.
  - **Source:** [Excluding Files from Upload (`.terraformignore`)](https://developer.hashicorp.com/terraform/cli/v1.12.x/cloud/settings#excluding-files-from-upload-with-terraformignore)

- **O8-Q07: True**
  - **Explanation:** Projects act as containers for workspaces, and team permissions assigned at the project level automatically cascade to all workspaces inside that project.
  - **Source:** [Projects Overview](https://developer.hashicorp.com/terraform/cloud-docs/projects)

- **O8-Q08: A, C**
  - **Explanation:** HCP Terraform Explorer lets you query across workspaces for drift status (**A**), Terraform versions, provider versions, and modules (**C**). It does not track stock prices (**B**) or uncommitted local laptop files (**D**).
  - **Source:** [Explorer](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/explorer)

- **O8-Q09: B (Eliminates long-lived static secrets via short-lived OIDC tokens)**
  - **Explanation:** Dynamic Provider Credentials mint short-lived credentials per run using OIDC workload identity, so no static AWS/Azure/GCP keys ever live in HCP Terraform. They do require configuring a cloud OIDC trust policy (**C** is false), eliminate manual static rotation (**A**), and have nothing to do with state locking (**D**).
  - **Source:** [Dynamic Provider Credentials](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/dynamic-provider-credentials)

- **O8-Q10: False**
  - **Explanation:** Simply add the `cloud {}` block and run `terraform init`. Terraform automatically detects your existing local `terraform.tfstate` and prompts to migrate it directly into HCP Terraform for you.
  - **Source:** [Migrate State to HCP Terraform](https://developer.hashicorp.com/terraform/cli/v1.12.x/cloud/settings)

- **O8-Q11: B (A successful `terraform apply` in `networking-prod`)**
  - **Explanation:** Run triggers only fire after the upstream source workspace finishes a **successful apply**, never on plans (**A**), failed runs (**C**), or draft PRs (**D**).
  - **Source:** [Run Triggers](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/settings/run-triggers)

- **O8-Q12: A, C (`Drift detection` and `Continuous validation`)**
  - **Explanation:** Health Assessments run background **drift detection** (**A**) and **continuous validation** of `check` blocks/conditions (**C**). HCP Terraform never auto-rolls back drift (**B**), and Cost Estimation (**D**) is a separate plan-stage feature.
  - **Source:** [Health Assessments](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/health)

- **O8-Q13: True**
  - **Explanation:** Using `workspaces { tags = ["app:web"] }` lets one configuration map to multiple tagged workspaces (which you switch between via `terraform workspace select` or `TF_WORKSPACE`).
  - **Source:** [HCP Terraform CLI Integration](https://developer.hashicorp.com/terraform/cli/v1.12.x/cloud/settings)

- **O8-Q14: B (`TFC_AWS_PROVIDER_AUTH`)**
  - **Explanation:** Setting `TFC_AWS_PROVIDER_AUTH = "true"` (or `"1"`) tells HCP Terraform to enable dynamic OIDC authentication for AWS (paired with `TFC_AWS_RUN_ROLE_ARN` specifying which IAM role to assume). `AWS_ACCESS_KEY_ID` (**A**) is for static keys, and **C** and **D** are not valid variables.
  - **Source:** [Dynamic Provider Credentials (AWS)](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/dynamic-provider-credentials/aws-configuration)

- **O8-Q15: True**
  - **Explanation:** Local execution mode runs `plan` and `apply` on your machine, while still using HCP Terraform as an encrypted, locked remote state backend.
  - **Source:** [Remote Operations](https://developer.hashicorp.com/terraform/cloud-docs/run/remote-operations)

- **O8-Q16: B (Developer team `Read`, administrator team `Admin`)**
  - **Explanation:** Least-privilege RBAC grants developers `Read` access so they can inspect runs and state safely, while administrators get `Admin` access for full management.
  - **Source:** [Teams and Permissions](https://developer.hashicorp.com/terraform/cloud-docs/users-teams-organizations/teams)

- **O8-Q17: A, C**
  - **Explanation:** `.terraformignore` specifies files/folders to exclude from remote upload (**A**) using `.gitignore`-style rules (**C**). It does not configure `cloud {}` settings (**B**) or variable values (**D**).
  - **Source:** [Excluding Files from Upload](https://developer.hashicorp.com/terraform/cli/v1.12.x/cloud/settings#excluding-files-from-upload-with-terraformignore)

- **O8-Q18: True**
  - **Explanation:** CLI `terraform plan` against a Remote-mode HCP Terraform workspace triggers a read-only **speculative plan** that never locks the workspace and never queues an apply.
  - **Source:** [Remote Operations](https://developer.hashicorp.com/terraform/cloud-docs/run/remote-operations)

- **O8-Q19: B (Selects which matching workspace to target)**
  - **Explanation:** `TF_WORKSPACE` chooses the active workspace when `cloud { workspaces { tags = [...] } }` matches multiple workspaces. `TF_CLOUD_HOSTNAME` overrides hostname (**A**).
  - **Source:** [CLI Integration Environment Variables](https://developer.hashicorp.com/terraform/cli/v1.12.x/cloud/settings#environment-variables)

- **O8-Q20: True**
  - **Explanation:** Priority Variable Sets sit at the very top of HCP Terraform's variable precedence hierarchy (with priority global and organization-owned sets outranking project-owned priority sets), overriding CLI `-var`/`TF_VAR_*` values, workspace-specific variables, and non-priority variable sets.
  - **Source:** [Variable Precedence](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/variables#precedence)

- **O8-Q21: B (`TF_TOKEN_app_terraform_io`)**
  - **Explanation:** Terraform CLI (1.2+) reads `TF_TOKEN_<hostname_with_underscores>` (so `TF_TOKEN_app_terraform_io` for `app.terraform.io`). `TFE_TOKEN` (**A**) authenticates the `hashicorp/tfe` provider, not Terraform CLI! **C** and **D** are invalid for CLI auth.
  - **Source:** [CLI Environment Variable Credentials (v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/config/config-file#environment-variable-credentials)

- **O8-Q22: B (Remote operations do not support saving local binary plan files)**
  - **Explanation:** In Remote execution mode, plans are generated and retained securely on HCP Terraform's servers, so saving a local `-out=tfplan` binary file is unsupported. (`-out` still works normally in local/S3 runs!)
  - **Source:** [Remote Operations](https://developer.hashicorp.com/terraform/cloud-docs/run/remote-operations)

- **O8-Q23: B (Run Tasks at `post-plan` stage with `mandatory` enforcement)**
  - **Explanation:** Run Tasks connect third-party external tools into `pre-plan`, `post-plan`, `pre-apply`, or `post-apply` checkpoints, with `mandatory` blocking the run on failure. Run Triggers (**A**) chain workspaces, Change Requests (**C**) track manual tasks, and Health Assessments (**D**) check drift/checks in the background.
  - **Source:** [Run Tasks](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/settings/run-tasks)

- **O8-Q24: C (`"t3.medium"`, workspace-specific variable)**
  - **Explanation:** Below priority variable sets and CLI-driven overrides (`-var` / `TF_VAR_*`), **workspace-specific variables** (`"t3.medium"`) override all non-priority variable sets (project-owned sets > org-owned sets; workspace-scoped > project-scoped > global). Same-tier conflicts resolve by UTF-8 lexical (alphabetical) order of the variable set name, not by failing the run (**D**).
  - **Source:** [Variable Precedence](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/variables#precedence)

- **O8-Q25: B (Update the Terraform Version setting on the `dev` workspace first)**
  - **Explanation:** Every workspace in HCP Terraform maintains its own Terraform Version setting, making staged upgrades (`dev` -> `staging` -> `prod`) safe and independent without forcing all workspaces to upgrade at once.
  - **Source:** [Workspace Settings](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/settings)

</details>

---

## Quick Revision Summary

- **Create Infrastructure (`8a`):** Connect via `cloud {}` block (mutually exclusive with `backend`). Workflows: **VCS-driven**, **CLI-driven**, **API-driven**. Execution modes: **Remote** (full governance), **Local** (state & lock only), **Agent** (private network). Auth CLI via `terraform login` or **`TF_TOKEN_app_terraform_io`** (`1.2+`, NOT `TFE_TOKEN`). `terraform plan -out=tfplan` is NOT supported in Remote mode.
- **Collaboration & Governance (`8b`):** Additive team RBAC (Org > Project > Workspace). **Sentinel / OPA** policies (`hard-mandatory`, `soft-mandatory`, `advisory`; OPA inspects `input.plan.resource_changes`). **Run Tasks** hook third-party tools (`pre-plan`, `post-plan`, `pre-apply`, `post-apply`; `mandatory` vs `advisory`). **Cost Estimation**, **Private Registry**, **Explorer**, **Change Requests**, **Notifications**.
- **Workspaces & Projects (`8c`):** HCP workspaces are independent deployments (unlike CLI workspaces). **Variable Precedence:** Priority sets (`Global` > `Org-owned Project` > `Org-owned Workspace` > `Project-owned Project` > `Project-owned Workspace`) > CLI `-var`/`-var-file` > CLI `TF_VAR_*` > Workspace-specific > Non-priority sets (project-owned > org-owned; workspace > project > global; lexical tie-break) > `*.auto.tfvars` > `terraform.tfvars` > `default`. **Run Triggers** fire on successful upstream `apply`. **Health Assessments** = Drift Detection + Continuous Validation.
- **Integrations (`8d`):** Env overrides (`TF_CLOUD_ORGANIZATION`, `TF_CLOUD_HOSTNAME`, `TF_WORKSPACE`), **Dynamic Provider Credentials** via OIDC (`TFC_AWS_PROVIDER_AUTH` + `TFC_AWS_RUN_ROLE_ARN`), `.terraformignore`, and per-workspace Terraform version pins.

---

## Official References

- [HCP Terraform Overview](https://developer.hashicorp.com/terraform/cloud-docs/overview)
- [Remote Operations](https://developer.hashicorp.com/terraform/cloud-docs/run/remote-operations)
- [CLI Configuration Credentials (`TF_TOKEN_*`, v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/config/config-file#environment-variable-credentials)
- [HCP Terraform CLI Integration (`cloud` block, v1.12.x)](https://developer.hashicorp.com/terraform/cli/v1.12.x/cloud/settings)
- [Teams and Permissions](https://developer.hashicorp.com/terraform/cloud-docs/users-teams-organizations/teams)
- [Policy Enforcement (Sentinel & OPA)](https://developer.hashicorp.com/terraform/cloud-docs/policy-enforcement)
- [OPA Policy Enforcement](https://developer.hashicorp.com/terraform/cloud-docs/policy-enforcement/opa)
- [Run Tasks](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/settings/run-tasks)
- [Projects Overview](https://developer.hashicorp.com/terraform/cloud-docs/projects)
- [Workspaces & Variable Precedence](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/variables)
- [Run Triggers](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/settings/run-triggers)
- [Health Assessments](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/health)
- [Dynamic Provider Credentials](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/dynamic-provider-credentials)

---

That is all eight objectives in the bag. From a 10-line local text file all the way to OIDC dynamic credentials and OPA policy checks, you stuck with it. (If a `hard-mandatory` Sentinel rule ever tries to block your celebratory coffee break today, tell it I approved a soft override.)

If Objective 8 landed under 70%, do not stress about it: HCP Terraform loves giving completely different features nearly identical names (`Run Tasks` vs `Run Triggers`, `TF_TOKEN_app_terraform_io` vs `TFE_TOKEN`, CLI vs HCP workspaces). I literally had to write them side by side on a sticky note before they stopped blurring together. Grab a breather, glance through the [Exam Cheat Sheet](./09-Terraform-Exam-Cheat-Sheet.md), and whenever you are ready, put everything to the test in the 40-question practice exam below.

Next up: [Exam Cheat Sheet](./09-Terraform-Exam-Cheat-Sheet.md) | [40 Mixed Scenario Practice](./10-Terraform-Scenario-Based-Practice.md) | [Troubleshooting Guide](./11-Terraform-Troubleshooting-Guide.md) | [Hands-On Labs Workbook](./12-Terraform-Hands-On-Labs.md) | [CLI Appendix](./CLI-Appendix.md)
