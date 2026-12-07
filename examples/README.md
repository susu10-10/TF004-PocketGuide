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

Runnable example directories are added alongside each upgraded objective chapter (`01-*` through `07-*`). Cloud-only and HCP Terraform walkthroughs remain inline in their respective chapters with provider, authentication, cost, and cleanup notes.
