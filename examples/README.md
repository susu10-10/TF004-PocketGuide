[← README](../README.md) | [Objective 1 →](../01-Infrastructure-as-Code-with-Terraform.md)

# Hands-On Examples (`examples/`)

This directory holds the runnable, local-first Terraform labs referenced throughout the **Terraform Associate (004) Pocket Guide**.

Every lab here is designed to run on your laptop for free, using `hashicorp/local`, `hashicorp/random`, and Terraform's built-in `terraform_data` resource, with **no cloud account or credentials required**.

---

## Prerequisites

- **Terraform CLI `>= 1.12.0`** ([Install Terraform](https://developer.hashicorp.com/terraform/install))
- Internet access on first run so `terraform init` can download the `local`, `random`, or `time` provider plugins from the public Terraform Registry

> **Version & validation note:** The Terraform Associate (004) exam tests against **Terraform 1.12**. Every example pins `required_version = ">= 1.12.0"` so both exam-era and newer CLIs can run it. Examples validated locally on Terraform `v1.15.8` are labelled accordingly and avoid post-1.12 features.

---

## How to Run Any Example

```bash
cd examples/<example-directory>
terraform init
terraform plan
terraform apply
```

When you finish an exercise, clean up the files it created:

```bash
terraform destroy
```

Do **not** commit `.terraform/`, `*.tfstate`, `*.tfstate.*`, or saved `*.tfplan` files (the repository's `.gitignore` excludes them).

---

## Validation Labels

Each example in the guide carries one of these labels:

| Label | Meaning |
|---|---|
| `✅ validated (fmt+validate)` | Passes `terraform fmt -check` and `terraform validate` (CLI version noted). |
| `▶️ executed locally` | Executed end-to-end (`init`, `plan`, `apply`, `destroy`) locally without cloud credentials. |
| `🧪 syntax-only` | Cloud, Vault, or HCP Terraform snippet kept inline for reading; not applied locally. |
| `⚠️ untested: <reason>` | Could not be validated automatically; reason stated. |

---

## Directory Layout

This directory contains **25 runnable local-first example directories** (`01-iac-local-file/` through `07c-verbose-logging/`) covering Objectives 1 through 7. Cloud-only and HCP Terraform walkthroughs remain inline in their respective chapters (including Objective 8) with provider, authentication, cost, and cleanup notes.

For the full progressive index with prerequisites, exact commands, expected output, verification checks, and cleanup instructions for every lab, open the [Terraform Hands-On Labs Workbook](../12-Terraform-Hands-On-Labs.md).

---

Next up: [Terraform Hands-On Labs Workbook](../12-Terraform-Hands-On-Labs.md) | [Objective 1: Infrastructure as Code with Terraform](../01-Infrastructure-as-Code-with-Terraform.md)
