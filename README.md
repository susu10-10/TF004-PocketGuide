# Terraform Associate (004) Pocket Guide

## Certification

<a href="https://www.credly.com/badges/35b5a2fc-d497-42a8-bb21-dbaaba952338/public_url" target="_blank">
  <img
    src="./assets/terraform-img.png"
    alt="HashiCorp Certified: Terraform Associate"
    width="90"
    height="90"
  />
</a>

A concise, practical study guide for the **HashiCorp Certified: Terraform Associate (004)** exam built to be free, local-first, and accurate to the **Terraform 1.12** exam baseline.

All technical explanations and references follow the [Terraform Language Documentation (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x) and HashiCorp's [Terraform Associate (004) Exam Content List](https://developer.hashicorp.com/terraform/tutorials/certification-004/associate-review-004).


## Why This Project Exists

I put this guide together because paid courses are not always in the budget, or a priority for everyone. The official Terraform documentation is without a doubt the best place to learn, but it is easy to get lost in it when you are starting out.

I used only the official docs to prepare for my exam and passed on the first try. I focused on the **core workflow** and **hands-on practice**, without needing to spin up paid cloud infrastructure (though cloud experience can certainly help).

All you need is your own computer, the `terraform` CLI installed, and a bit of steady practice. In this guide, I am **_paying it forward_** by turning those notes into a free, structured resource you can trust for both real work and the 004 exam.



## Who This Guide Is For & Study Paths

| Audience | What you will get | Recommended path |
|---|---|---|
| **Beginners** | Learn Infrastructure as Code (IaC) and Terraform from scratch. No prior cloud, networking, or programming background is assumed, and you can run every core lab on your laptop for free. | Read Objectives **1 to 8** in order (keep the [Beginner Cloud Glossary](./Glossary.md) handy if cloud terms like VPC, S3, or IAM are new). Run each local lab in [examples/](./examples/README.md) as you go, and take the chapter quiz before moving on. |
| **Practitioners** | Look up a concept, CLI flag, state command, or comparison in under a minute with current Terraform 1.12 syntax and clear deprecation warnings. | Jump straight to the relevant chapter via the Table of Contents below or open the [CLI Appendix](./CLI-Appendix.md). |
| **004 Exam Candidates** | Match scenarios to the exact 004 sub-objectives (`1a` to `8d`), rule out distractors with clear reasons, and revise fast. | Focus on the 004 emphasis areas (`4f` dependencies/lifecycle, `4g` custom conditions, `4h` ephemeral values/write-only args/Vault, `6b` S3 `use_lockfile`, `8c` projects/variable sets), review every **"How HashiCorp Can Test This"** section, and drill the chapter quizzes. |



## Table of Contents (Official 004 Objectives)

| # | Official Objective (004) | Sub-Objectives | Chapter |
|---|---|---|---|
| **1** | Infrastructure as Code (IaC) with Terraform | `1a` to `1c` | [01-Infrastructure-as-Code-with-Terraform.md](./01-Infrastructure-as-Code-with-Terraform.md) |
| **2** | Terraform fundamentals | `2a` to `2d` | [02-Terraform-fundamentals.md](./02-Terraform-fundamentals.md) |
| **3** | Core Terraform workflow | `3a` to `3g` | [03-Core-Terraform-workflow.md](./03-Core-Terraform-workflow.md) |
| **4 (Part 1)** | Terraform configuration: Resources, Data, Variables & Types | `4a` to `4d` | [04-Terraform-configuration-part-1.md](./04-Terraform-configuration-part-1.md) |
| **4 (Part 2)** | Terraform configuration: Expressions, Dependencies, Conditions & Sensitive Data | `4e` to `4h` | [04-Terraform-configuration-part-2.md](./04-Terraform-configuration-part-2.md) |
| **5** | Terraform modules | `5a` to `5d` | [05-Terraform-modules.md](./05-Terraform-modules.md) |
| **6** | Terraform state management | `6a` to `6d` | [06-Terraform-state-management.md](./06-Terraform-state-management.md) |
| **7** | Maintain infrastructure with Terraform | `7a` to `7c` | [07-Maintain-infrastructure-with-terraform.md](./07-Maintain-infrastructure-with-terraform.md) |
| **8** | HCP Terraform | `8a` to `8d` | [08-Hcp-Terraform-1.md](./08-Hcp-Terraform-1.md) |
| **Cheat Sheet** | Exam Quick-Revision Sheet | All objectives (`1a` to `8d`) | [09-Terraform-Exam-Cheat-Sheet.md](./09-Terraform-Exam-Cheat-Sheet.md) |
| **Practice Exam** | 40 Mixed Cross-Objective Scenarios | `MIX-Q01` to `MIX-Q40` | [10-Terraform-Scenario-Based-Practice.md](./10-Terraform-Scenario-Based-Practice.md) |
| **Troubleshooting** | Symptom-to-Fix Diagnostic Index | Common CLI & HCP errors | [11-Terraform-Troubleshooting-Guide.md](./11-Terraform-Troubleshooting-Guide.md) |
| **Workbook** | Hands-On Labs Workbook | Index over 25 `examples/` labs | [12-Terraform-Hands-On-Labs.md](./12-Terraform-Hands-On-Labs.md) |
| **Appendix** | Terraform CLI Quick Reference | Commands & CI patterns | [CLI-Appendix.md](./CLI-Appendix.md) |
| **Glossary** | Beginner Cloud & Infrastructure Glossary | Plain-English cloud & DevOps terms | [Glossary.md](./Glossary.md) |
| **Labs** | Local Hands-On Examples | Runnable `examples/` guide | [examples/README.md](./examples/README.md) |



## Quick Start: Zero-Cloud Terraform in 10 Lines

You do not need an AWS, Azure, or GCP account to practice Terraform. The `hashicorp/local` provider lets you run the full `init` → `plan` → `apply` → `destroy` workflow right on your laptop:

```hcl
terraform {
  required_version = ">= 1.12.0"
  required_providers {
    local = { source = "hashicorp/local", version = "~> 2.5" }
  }
}

resource "local_file" "hello" {
  filename = "${path.module}/hello.txt"
  content  = "Terraform manages this file declaratively."
}
```

Save this as `main.tf` in an empty folder and run `terraform init`, `terraform plan`, and `terraform apply`. When you are done experimenting, run `terraform destroy` to clean up.



## Version & Source Policy

- **Exam baseline:** HashiCorp's Terraform Associate (004) exam tests against **Terraform 1.12**. Documentation links are pinned to `v1.12.x` where versioned URLs exist.
- **Version labels:** Features tied to specific releases are labelled inline (for example, `import` blocks `1.5+`, ephemeral values `1.10+`, write-only arguments `1.11+`).
- **Beyond 1.12:** Features introduced after Terraform 1.12 appear only in clearly marked `Beyond the exam (Terraform 1.13+)` callouts and never in practice quizzes.
- **Deprecated features:** Older patterns you may still encounter in the wild (such as S3 `dynamodb_table` locking, `terraform refresh`, or `terraform taint`) are shown only as *recognise and avoid*, labelled **Deprecated**, next to their modern replacement.
- **Local validation note:** Runnable examples pin `required_version = ">= 1.12.0"` so both exam-era and newer Terraform CLIs can run them. Where examples are validated on a newer local Terraform CLI (such as `1.15.8`), the validation label states the exact CLI version used.



## Hands-On Labs & Validation Labels

Core labs use local-only providers (`hashicorp/local`, `hashicorp/random`, and Terraform's built-in `terraform_data` resource) so you can run them without cloud credentials or bills. Cloud and HCP Terraform snippets are used only when a concept requires them, and always note the provider, auth method, likely cost, and cleanup steps.

See [examples/README.md](./examples/README.md) for prerequisites and lab instructions. Every code example carries one of these verification labels:

| Label | Meaning |
|---|---|
| `✅ validated (fmt+validate)` | Checked with `terraform fmt -check` and `terraform validate` (exact Terraform CLI version stated). |
| `▶️ executed locally` | Actually run end-to-end (`init`, `plan`, `apply`, `destroy`) on a local machine with zero cloud credentials. |
| `🧪 syntax-only` | Cloud, Vault, or HCP Terraform configuration illustrated for reading/reference; not applied locally. |
| `⚠️ untested: <reason>` | Could not be verified automatically; reason stated explicitly. |



## How the Practice Questions Work

- **Original practice material:** Every quiz in this guide consists of **original certification-style practice questions** written from the public Terraform documentation. They are not official HashiCorp exam questions and do not reproduce real exam content.
- **Exam strategy disclaimer:** Each chapter's **"How HashiCorp Can Test This"** section reflects general study strategy, terminology contrasts, and common practitioner mistakes, not knowledge of undisclosed exam questions.
- **Hidden answers:** Answers live inside collapsible `<details>` (`Show answers`) blocks at the end of each quiz so you can test yourself before checking explanations.
- **Verified question counts (TF004 Pocket Guide 2.0 complete):**

| Objective | Chapter Quiz Target | Status |
|---|---:|---|
| Obj 1: IaC with Terraform | ≥ 25 | 25 verified (`O1-Q01` to `O1-Q25`) |
| Obj 2: Terraform fundamentals | ≥ 25 | 25 verified (`O2-Q01` to `O2-Q25`) + 12 mini-quiz |
| Obj 3: Core Terraform workflow | ≥ 25 | 25 verified (`O3-Q01` to `O3-Q25`) + 21 mini-quiz |
| Obj 4: Terraform configuration (Parts 1 & 2) | ≥ 35 | 39 verified (`O4-Q01` to `O4-Q39`) + 24 mini-quiz |
| Obj 5: Terraform modules | ≥ 25 | 25 verified (`O5-Q01` to `O5-Q25`) + 12 mini-quiz |
| Obj 6: Terraform state management | ≥ 30 | 30 verified (`O6-Q01` to `O6-Q30`) + 12 mini-quiz |
| Obj 7: Maintain infrastructure with Terraform | ≥ 15 | 18 verified (`O7-Q01` to `O7-Q18`) + 9 mini-quiz |
| Obj 8: HCP Terraform | ≥ 20 | 25 verified (`O8-Q01` to `O8-Q25`) + 12 mini-quiz |
| Mixed cross-objective scenarios | 40 | 40 verified (`MIX-Q01` to `MIX-Q40`) |
| **Total** | **≥ 240** | **252 main verified (212 chapter + 40 mixed) + 102 mini-quiz = 354 total** |



## Official HashiCorp Resources for the 004 Exam

- [Exam Content List: Terraform Associate (004)](https://developer.hashicorp.com/terraform/tutorials/certification-004/associate-review-004)
- [Official Study Guide: Terraform Associate (004)](https://developer.hashicorp.com/terraform/tutorials/certification-004/associate-study-004)
- [Official Sample Questions: Terraform Associate (004)](https://developer.hashicorp.com/terraform/tutorials/certification-004/associate-questions-004)
- [Terraform Language Documentation (v1.12.x)](https://developer.hashicorp.com/terraform/language/v1.12.x)



## License

MIT License: free to use, share, and modify.



## Contributions

Pull requests and issue reports are welcome! Help improve this guide by reporting technical bugs, clarifying beginner explanations, or suggesting better local examples. Let's make this guide better together.
