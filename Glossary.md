[← README](./README.md) | [Objective 1: IaC with Terraform →](./01-Infrastructure-as-Code-with-Terraform.md) | [Exam Cheat Sheet →](./09-Terraform-Exam-Cheat-Sheet.md)

# Beginner Cloud & Infrastructure Glossary

New to cloud computing, networking, or DevOps? No problem at all. You do **not** need a cloud account to learn Terraform, and you do not need to memorize every AWS or Azure service for the 004 exam. Keep this page open whenever a cloud acronym pops up in a scenario or example.

---

## Cloud Compute, Storage & Networking

| Term | Plain-English Meaning |
|---|---|
| **AMI (Amazon Machine Image)** | A pre-built operating-system template (like Ubuntu Linux or Windows Server) that AWS copies when launching a new virtual server. |
| **Availability Zone (AZ)** | One or more physically separate data centres inside a cloud Region, with independent power and cooling so an outage in one does not take down the whole Region. |
| **Azure Blob Storage** | Microsoft Azure's cloud storage service for files/objects (Microsoft's equivalent of Amazon S3). Supports remote Terraform state with native lease locking. |
| **CIDR (e.g., `10.0.0.0/16`)** | A compact notation for a block of IP addresses. The number after `/` sets the block size: `/16` holds 65,536 addresses; `/24` holds 256 addresses. |
| **Container / Docker / Kubernetes** | A lightweight way to package an app with everything it needs to run (Docker builds/runs containers; Kubernetes schedules and scales many containers across servers). |
| **DNS (Domain Name System)** | The internet's phonebook that translates human-friendly names like `example.com` into numeric IP addresses. |
| **DynamoDB** | AWS's managed NoSQL key-value database. Previously used for S3 Terraform state locking (`dynamodb_table`), which is now **deprecated** in Terraform 1.12 in favour of S3-native `use_lockfile = true`. |
| **EC2 (Elastic Compute Cloud)** | AWS's service for renting virtual servers (virtual machines) on demand (`aws_instance`). |
| **GCS (Google Cloud Storage)** | Google Cloud's object/file storage service (Google's equivalent of Amazon S3). Supports remote Terraform state with native object locking. |
| **Load Balancer** | A traffic cop sitting in front of multiple servers that spreads incoming user requests across healthy servers so no single server gets overwhelmed. |
| **NAT Gateway** | A networking bridge that lets servers inside a private subnet reach out to the internet (for software updates) without letting the public internet reach back in. |
| **RDS (Relational Database Service)** | AWS's managed SQL database service (PostgreSQL, MySQL, etc.) where AWS handles patching and backups (`aws_db_instance`). |
| **Region (e.g., `us-east-1`, `eu-west-1`)** | A geographic area (such as Northern Virginia or Ireland) where a cloud provider operates a cluster of data centres. |
| **S3 (Amazon Simple Storage Service)** | AWS's cloud object/file storage service. Files are stored in containers called **buckets** (`aws_s3_bucket`). Widely used as a remote Terraform state backend. |
| **Security Group** | A virtual firewall attached to cloud servers or databases that controls which network ports (like port `443` for HTTPS) are allowed in or out. |
| **Subnet** | A smaller slice of IP addresses carved out of a VPC (often split into "public" subnets with internet access and "private" subnets for databases). |
| **VPC (Virtual Private Cloud)** | Your own isolated, private virtual network inside a public cloud where your servers and databases live. |

---

## Security, Identity, Policy & Secrets

| Term | Plain-English Meaning |
|---|---|
| **HashiCorp Vault** | A dedicated secrets manager that securely stores passwords/API keys and can generate temporary, short-lived cloud credentials on the fly. |
| **IAM (Identity and Access Management)** | A cloud provider's permission system controlling *who* (users, apps, pipelines) is allowed to do *what* (read, create, delete) on which cloud resources. |
| **KMS / SSE-KMS** | **Key Management Service**, a cloud service that creates and protects encryption keys. **SSE-KMS** means Server-Side Encryption using a KMS key (for example, encrypting S3 state files at rest). |
| **OIDC (OpenID Connect)** | A modern identity protocol that lets a CI pipeline or HCP Terraform prove its identity to AWS/Azure/GCP and receive short-lived temporary credentials automatically, with zero long-lived static keys to rotate or leak. |
| **OPA / Rego** | **Open Policy Agent**, an open-source Policy-as-Code engine (written in the **Rego** language) that automatically checks Terraform execution plans against security or cost rules before `apply`. |
| **RBAC (Role-Based Access Control)** | Granting permissions to roles or teams (like "Read-Only" or "Plan-Only") rather than managing permissions one individual at a time. |
| **Sentinel** | HashiCorp's built-in Policy-as-Code framework inside HCP Terraform (paid tiers) that inspects Terraform plans before `apply` using `advisory`, `soft-mandatory`, or `hard-mandatory` rules. |
| **SSH (Secure Shell)** | An encrypted command-line connection used to log into a remote Linux server over a network. |
| **TLS / HTTPS** | The encryption protocol that protects network traffic in transit (the padlock icon in your browser, using a TLS certificate). |

---

## DevOps, Automation & Data Formats

| Term | Plain-English Meaning |
|---|---|
| **API (Application Programming Interface)** | A structured doorway that lets software (like a Terraform provider) send requests to a service (like AWS or GitHub) automatically over the network instead of a human clicking buttons. |
| **CI/CD (Continuous Integration / Continuous Delivery)** | Automated pipelines (such as GitHub Actions or GitLab CI) that automatically run checks (`fmt`, `validate`, `plan`) and deploy changes whenever code is pushed to Git. |
| **HCL (HashiCorp Configuration Language)** | The human-friendly declarative language used in `.tf` files. |
| **Idempotency** | The property that running the exact same operation multiple times produces the exact same end result without creating duplicates. |
| **JSON (JavaScript Object Notation)** | A structured, machine-friendly text format using `{ "key": "value" }` pairs. Terraform stores state files (`terraform.tfstate`) in JSON. |
| **SaaS (Software as a Service)** | Hosted web software you subscribe to instead of installing on your own servers (for example, GitHub, Datadog, Cloudflare, or HCP Terraform). |
| **VCS (Version Control System)** | Tools like **Git** (hosted on GitHub, GitLab, or Bitbucket) that track every edit to your code, enable peer reviews via pull requests, and let you roll back mistakes. |
| **Webhook** | An automatic HTTP notification one service sends to another URL whenever an event happens (for example, HCP Terraform notifying a third-party Run Task scanner right after a plan completes). |
| **YAML** | A clean, indentation-based text format commonly used for configuration files (such as GitHub Actions workflows or Kubernetes manifests). |

---

Next up: [Objective 1: Infrastructure as Code with Terraform](./01-Infrastructure-as-Code-with-Terraform.md) | [Return to README](./README.md)
