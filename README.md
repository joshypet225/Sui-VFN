# Sui-VFN — Sui Fullnode Infrastructure on Azure

Sui-VFN is an infrastructure-as-code project for deploying a **Sui Testnet full node environment on Microsoft Azure**.

The project uses **Terraform** to provision the Azure infrastructure and **cloud-init + Docker Compose** to bootstrap the VM with the Sui node, indexer, PostgreSQL, Prometheus, and Grafana.

The design focuses on repeatable deployment, persistent storage, network isolation, monitoring, and automated node initialization.

---

## Architecture

```text
                         Internet
                            |
                     Azure Public IP
                            |
                     +--------------+
                     | Azure Bastion|
                     +------+-------+
                            |
                            | SSH management
                            v
+----------------------------------------------------------------+
|                    Azure Virtual Network                       |
|                    192.40.0.0/16                               |
|                                                                |
|  +-------------------------+    +----------------------------+ |
|  | AzureBastionSubnet      |    | vm-subnet                  | |
|  | 192.40.7.0/24           |    | 192.40.5.0/24              | |
|  |                         |    |                            | |
|  | Azure Bastion           |    | Linux VM                   | |
|  +-------------------------+    | Standard_E8ads_v5          | |
|                                 |                            | |
|                                 | +------------------------+ | |
|                                 | | Docker                 | | |
|                                 | |                        | | |
|                                 | | Sui Fullnode           | | |
|                                 | | Sui Indexer            | | |
|                                 | | PostgreSQL             | | |
|                                 | | Prometheus             | | |
|                                 | | Grafana                | | |
|                                 | +------------------------+ | |
|                                 +----------------------------+ |
|                                                                |
|  Network Security Group (NSG) attached to vm-subnet           |
+----------------------------------------------------------------+
              |
              v
       Azure Monitor
              |
       Log Analytics
              |
       Metric Alerts
              |
          Email Alert
```

### Core components

| Layer | Component | Purpose |
|---|---|---|
| IaC | Terraform | Creates and manages Azure infrastructure |
| Cloud | Microsoft Azure | Hosts the Sui environment |
| Network | Azure VNet | Provides private network isolation |
| Network | Azure Bastion | Secure administrative access |
| Security | Network Security Group | Controls VM traffic |
| Compute | Azure Linux VM | Runs the Sui stack |
| Containerization | Docker / Docker Compose | Runs application services |
| Blockchain | Sui Fullnode | Connects to Sui Testnet |
| Indexing | Sui Indexer | Processes blockchain data |
| Database | PostgreSQL 15 | Stores indexer data |
| Monitoring | Prometheus | Collects application metrics |
| Visualization | Grafana | Provides dashboards |
| Monitoring | Azure Monitor | Collects VM diagnostics and metrics |
| Logging | Log Analytics Workspace | Centralizes Azure monitoring data |
| Alerting | Azure Monitor Action Group | Sends critical alerts |
| Storage | Managed Data Disk | Provides persistent storage for Sui data |
| Storage | Premium OS/Data disks | Supports VM and blockchain workloads |

---

## Project Structure

```text
.
├── association.tf
├── cloud-init.yaml
├── main.tf
├── monitor.tf
├── network.tf
├── variable.tf
├── vm.tf
├── terraform.tfvars
└── README.md
```

### File responsibilities

#### `main.tf`

Defines:

- Terraform version requirement
- AzureRM provider
- Random provider
- Azure authentication configuration

#### `network.tf`

Creates the core Azure networking resources:

- Resource Group
- Virtual Network
- Subnets
- Public IP addresses
- Azure Bastion
- Network Interface
- Network Security Group
- Network Security Rules

The VNet uses:

```text
192.40.0.0/16
```

The VM subnet uses:

```text
192.40.5.0/24
```

The Bastion subnet uses:

```text
192.40.7.0/24
```

#### `association.tf`

Associates the Network Security Group with the VM subnet.

#### `vm.tf`

Creates:

- Azure Storage Account
- Azure Linux VM
- OS disk configuration
- 500 GB managed data disk
- Data disk attachment
- SSH authentication
- cloud-init configuration
- Boot diagnostics

The VM is configured as:

```text
Standard_E8ads_v5
```

The operating system is:

```text
Ubuntu Server 22.04 LTS Gen2
```

#### `monitor.tf`

Creates the monitoring stack at the Azure platform level:

- Log Analytics Workspace
- VM diagnostic settings
- Azure Monitor Action Group
- CPU metric alert

The configured CPU alert triggers when average VM CPU usage exceeds:

```text
80%
```

#### `variable.tf`

Defines configurable values including:

- Azure credentials
- deployment location
- resource naming prefix
- subnet configuration
- public IP names
- NSG rules
- PostgreSQL password
- Grafana password
- Grafana administrator username

#### `cloud-init.yaml`

Bootstraps the VM after deployment.

It:

1. Waits for the attached data disk.
2. Creates a GPT partition.
3. Formats the disk as `ext4`.
4. Mounts it at `/opt/sui`.
5. Installs required Linux packages.
6. Installs Docker and Docker Compose.
7. Creates Prometheus configuration.
8. Creates Grafana provisioning configuration.
9. Creates the Docker Compose stack.
10. Downloads Sui node configuration and genesis data.
11. Adjusts configuration paths for the Docker environment.
12. Starts the environment.

---

# Sui Container Stack

The VM runs the following Docker services.

## 1. Sui Fullnode

Image:

```text
mysten/sui-node:testnet-v1.64.1
```

The node exposes:

```text
8080
9000
8084/udp
9184
```

Port `9184` is used for Prometheus metrics.

The node configuration is modified during bootstrap so that services bind to the Docker network rather than only to localhost.

---

## 2. Sui Indexer

Image:

```text
mysten/sui-indexer:testnet
```

The indexer connects to the Sui node through:

```text
http://sui-node:9000
```

and stores indexed data in PostgreSQL.

---

## 3. PostgreSQL

Image:

```text
postgres:15-alpine
```

The database is configured as:

```text
Database: sui_indexer_db
User: sui_indexer_user
```

Persistent PostgreSQL data is stored under:

```text
/opt/sui/postgresdb
```

A health check using `pg_isready` ensures PostgreSQL is ready before dependent services use it.

---

## 4. Prometheus

Image:

```text
prom/prometheus:latest
```

Prometheus scrapes:

```text
sui-node:9184
localhost:9090
```

The configured scrape interval is:

```text
15 seconds
```

Prometheus data is persisted under:

```text
/opt/sui/prometheus-data
```

Retention is configured for:

```text
15 days
```

---

## 5. Grafana

Image:

```text
grafana/grafana:latest
```

Grafana runs on:

```text
3000
```

Prometheus is automatically configured as the default Grafana datasource.

---

## 6. Sui Tools

Image:

```text
mysten/sui-tools:testnet-v1.64.1
```

The container downloads the latest Sui Testnet formal snapshot before the Sui node starts.

The snapshot is stored in:

```text
/opt/sui/db
```

This allows the node to initialize from an existing Testnet state rather than starting with an empty database.

---

# Monitoring Architecture

The project implements monitoring at two levels.

## Application monitoring

```text
Sui Fullnode
      |
      | /metrics
      v
Prometheus
      |
      v
Grafana
```

Prometheus collects metrics from the Sui node and Grafana provides visualization.

## Azure infrastructure monitoring

```text
Azure Linux VM
      |
      v
Azure Monitor Diagnostic Settings
      |
      v
Log Analytics Workspace
      |
      v
Azure Monitor Alert
      |
      v
Action Group
      |
      v
Email notification
```

The Terraform configuration creates a CPU alert that fires when:

```text
Average CPU > 80%
```

---

# Network Security

The VM subnet is protected by an Azure Network Security Group.

The current rules include:

### Validator/application traffic

TCP:

```text
8080
8081
9000
9184
9090
3000
```

### SSH

TCP:

```text
22
```

The current configuration restricts SSH to the configured source IP.

Before deployment, replace the example source IP in `security_rules` with your own trusted administrative IP.

### P2P / state synchronization

UDP:

```text
8084
```

### Outbound connectivity

The configuration permits outbound traffic required by the environment, including:

```text
443
8081
8443
8084
```

> **Security note:** Review every NSG rule before deploying this project to a production environment. In particular, avoid exposing management and monitoring interfaces such as SSH, Grafana, and Prometheus directly to the public internet unless there is a deliberate security design around them.

---

# Persistent Storage

The VM has:

## OS Disk

```text
100 GB
Premium_LRS
```

## Data Disk

```text
500 GB
Premium_LRS
```

The data disk is mounted at:

```text
/opt/sui
```

The Sui database, PostgreSQL data, Prometheus data, configuration, and other persistent application files are stored under this mount.

---

# Prerequisites

Before deploying, install/configure:

- Terraform `>= 1.1.0`
- An Azure subscription
- An Azure service principal with sufficient permissions
- An SSH key pair
- Azure CLI
- Git

The project currently uses:

```text
azurerm ~> 4.4.0
random 3.4.3
```

The deployment also assumes that the SSH public key exists at:

```text
~/.ssh/id_ed25519.pub
```

If your key is stored elsewhere, update the `file()` reference in `vm.tf`.

---

# Azure Authentication

The Azure provider expects:

```hcl
client_id
client_secret
subscription_id
tenant_id
```

These are declared as sensitive Terraform variables.

A safer approach is to provide them through environment variables rather than committing them to Git.

For example:

```bash
export TF_VAR_client_id="..."
export TF_VAR_client_secret="..."
export TF_VAR_subscription_id="..."
export TF_VAR_tenant_id="..."
```

Similarly, provide the application credentials:

```bash
export TF_VAR_postgres_password="..."
export TF_VAR_grafana_password="..."
export TF_VAR_grafana_admin="..."
```

**Do not commit secrets or `terraform.tfvars` containing real credentials to the repository.**

Add sensitive files to `.gitignore`.

---

# Deployment

## 1. Clone the repository

```bash
git clone <your-repository-url>
cd <repository-directory>
```

## 2. Initialize Terraform

```bash
terraform init
```

This downloads the required Terraform providers.

## 3. Validate the configuration

```bash
terraform validate
```

## 4. Review the execution plan

```bash
terraform plan
```

Review the resources Terraform intends to create before continuing.

## 5. Deploy

```bash
terraform apply
```

Confirm the deployment when Terraform asks for approval.

---

# Post-Deployment

After Terraform finishes, verify that the VM and supporting resources are running.

On the VM, check Docker:

```bash
sudo systemctl status docker
```

Check the containers:

```bash
docker ps
```

You should see services corresponding to:

```text
sui-node
sui-indexer
sui-indexer-db
prometheus
grafana
sui-tools
```

Check Docker Compose:

```bash
cd /opt/sui
docker compose ps
```

---

# Checking the Sui Node

View the Sui node logs:

```bash
docker logs -f sui-node
```

Check the node health/metrics endpoint:

```bash
curl http://localhost:9184/metrics
```

You can also inspect the container health status:

```bash
docker inspect sui-node --format='{{.State.Health.Status}}'
```

---

# Checking the Indexer

View indexer logs:

```bash
docker logs -f sui-indexer
```

Check PostgreSQL:

```bash
docker logs -f sui-indexer-db
```

The indexer depends on both PostgreSQL and the Sui node being healthy.

---

# Monitoring

Prometheus:

```text
http://<VM-IP>:9090
```

Grafana:

```text
http://<VM-IP>:3000
```

For a production deployment, these interfaces should **not** be exposed publicly without appropriate access controls.

Azure Monitor and Log Analytics can be used to monitor VM-level metrics and diagnostics.

---

# Configuration Flow

The deployment follows this sequence:

```text
Terraform
   |
   +--> Resource Group
   |
   +--> VNet + Subnets
   |
   +--> Public IPs
   |
   +--> Azure Bastion
   |
   +--> NSG + Rules
   |
   +--> NIC
   |
   +--> Storage Account
   |
   +--> Linux VM
   |
   +--> Managed Data Disk
   |
   +--> Azure Monitor
            |
            v
      cloud-init
            |
            +--> Format /opt/sui
            |
            +--> Install Docker
            |
            +--> Create configuration
            |
            +--> Download Sui configuration
            |
            +--> Download Testnet snapshot
            |
            +--> Start Docker Compose
                         |
                         +--> Sui Fullnode
                         +--> Sui Indexer
                         +--> PostgreSQL
                         +--> Prometheus
                         +--> Grafana
```

---

# Infrastructure Design Decisions

## Why Terraform?

Terraform makes the infrastructure reproducible.

Instead of manually creating the Azure resources, the entire environment can be defined as code and recreated consistently.

This also makes the project easier to:

- version control
- review
- modify
- automate
- destroy and recreate
- integrate into CI/CD

## Why Azure Bastion?

Azure Bastion provides a managed path for administrative access to the VM without requiring the VM itself to be the primary public SSH endpoint.

The current Terraform configuration still assigns a public IP to the VM NIC, so the network design should be reviewed if the goal is a fully private VM architecture.

## Why a separate data disk?

Blockchain and indexer workloads can generate substantial persistent data.

Separating application data from the OS disk provides a clearer storage boundary and makes the data volume easier to manage independently.

## Why Docker?

Docker isolates the different components of the Sui environment:

```text
Sui Node
Indexer
PostgreSQL
Prometheus
Grafana
Sui Tools
```

Each service can therefore be upgraded, restarted, inspected, and managed independently.

---

# Current Limitations / Production Considerations

This project is primarily a **learning and infrastructure engineering project** and should be reviewed before production use.

Areas that should be strengthened include:

### Secrets management

Terraform variables are marked sensitive, but the deployment still passes credentials into cloud-init and writes them into:

```text
/opt/sui/.env
```

A production architecture should consider Azure Key Vault or another dedicated secret-management solution.

### Public exposure

The current NSG rules allow several application and monitoring ports from broad sources.

Restrict these according to the actual Sui network requirements and administrative access model.

### VM public IP

The VM NIC currently has a public IP while Azure Bastion is also deployed.

A hardened design could remove direct public access to the VM and use Bastion for management.

### Container image tags

Some images use:

```text
latest
```

For reproducible production deployments, pin images to explicit versions.

### Backup and disaster recovery

The Terraform configuration creates persistent storage, but it does not currently implement a complete backup and disaster-recovery strategy.

A production implementation should define:

- backup frequency
- retention
- recovery point objective (RPO)
- recovery time objective (RTO)
- restore testing
- secondary-region strategy

### Infrastructure state

Terraform state should be stored securely, preferably in a remote backend with access control and state locking rather than relying on a local state file.

---

# Cleanup

To destroy the environment:

```bash
terraform destroy
```

Review the resources carefully before confirming.

Because the Terraform provider configuration disables the resource group's deletion protection behavior, destroying the deployment can remove the resources created by the project.

---

# Technologies

- Terraform
- Microsoft Azure
- Azure Virtual Network
- Azure Bastion
- Azure Network Security Groups
- Azure Monitor
- Log Analytics
- Ubuntu Server
- Docker
- Docker Compose
- Sui
- PostgreSQL
- Prometheus
- Grafana
- cloud-init

---

# Project Purpose

Sui-VFN demonstrates how a blockchain infrastructure workload can be provisioned and operated using cloud infrastructure-as-code principles.

The project combines:

```text
Infrastructure as Code
        +
Cloud Networking
        +
Linux
        +
Containerization
        +
Blockchain Infrastructure
        +
Observability
        +
Automation
```

The goal is not only to run a Sui fullnode, but to demonstrate the engineering workflow required to provision, configure, monitor, and maintain a multi-service cloud workload in a repeatable way.

---

## Author

**Olagunju Joshua**

Computer Science | Cloud & DevOps Engineering

Technologies of interest:

- Microsoft Azure
- Terraform
- Docker
- CI/CD
- Cloud Infrastructure
- DevOps
- Blockchain Infrastructure
