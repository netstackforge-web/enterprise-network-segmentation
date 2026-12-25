# **Multi-Tier Enterprise Infrastructure & Zero-Trust Network Segmentation**

## Executive Summary
This repository documents the design, deployment, and validation of an isolated, multi-tier enterprise network environment hosted on bare-metal virtualization hardware. Built to simulate production NOC and Systems Engineering standards, the architecture enforces Layer 2 link aggregation (802.3ad LACP), 802.1Q VLAN segmentation, stateful inter-VLAN firewall policies, and automated Infrastructure-as-Code (IaC) provisioning using Terraform and Ansible.

---

## Architecture & Hardware Stack
* **Firewall / Inter-VLAN Router:** pfSense CE (2x 1GbE LACP `lagg0` trunk)
* **Core/Access Switching:** Cisco Catalyst Layer 2 Switch (2x 802.3ad Port-Channels + dedicated OOB management port)
* **Hypervisor:** Proxmox VE on Lenovo ThinkStation P520 (2x 1GbE LACP `bond0` -> VLAN-aware bridge `vmbr0`)
* **Automation & Workloads:** Terraform, Ansible, Nginx (Open-Source Reverse Proxy), PostgreSQL (Open-Source RDBMS)

![Network Topology](docs/ent-infra-topology.png)

---

## Network Segmentation & IP Addressing Plan

| VLAN ID | Name | Subnet / Gateway | Hosted Workloads | Firewall Policy Summary |
| :--- | :--- | :--- | :--- | :--- |
| **VLAN 100** | `CORP-MGMT` | `10.10.100.0/26` (`.1`) | Ansible & Terraform Bastion Host | Full SSH (`22`) access to VLANs 110 & 120; outbound WAN restricted to OS/package updates. |
| **VLAN 120** | `PROD-APPS` | `10.10.120.0/26` (`.1`) | Nginx Reverse Proxy Server | Inbound HTTP/HTTPS (`80`/`443`); outbound to VLAN 120 restricted to PostgreSQL (`5432`). |
| **VLAN 110** | `PROD-DATA` | `10.10.110.0/26` (`.1`) | PostgreSQL Database Server | **Zero WAN access.** Inbound restricted to TCP `5432` from VLAN 110 and TCP `22` from VLAN 100. |

---

## Infrastructure-as-Code (IaC) Workflow
1. **Provisioning (Terraform):** From the `CORP-MGMT` control node (`10.10.100.10`), Terraform authenticates via API token to Proxmox VE to clone cloud-init Linux templates, assign static IP addresses, and tag virtual NICs onto `vmbr0` (`VLAN 110` & `VLAN 120`).
2. **Configuration Management (Ansible):** Ansible inventories group hosts by tier (`[web_tier]`, `[db_tier]`), deploying hardened SSH configurations, installing **Nginx** on `VLAN 110`, and configuring **PostgreSQL** (`pg_hba.conf` restricted to `10.10.110.0/26`) on `VLAN 120`.

---

## Repository Structure
```text
├── README.md                      # Architecture overview, VLAN matrix, and IaC workflow
├── configs/
│   ├── cisco-catalyst.cfg         # Sanitized running-config (Port-Channels 1-2, VLANs, OOB port)
│   ├── proxmox-interfaces         # /etc/network/interfaces (802.3ad bond0 & VLAN-aware vmbr0)
│   └── pfsense-firewall-matrix.md # Stateful ACL rules and RFC1918 isolation aliases
├── iac/
│   ├── terraform/                 # Proxmox VM provisioning HCL files (sanitized variables)
│   └── ansible/                   # Playbooks for Nginx reverse proxy & PostgreSQL deployment
└── validation/
    └── segmentation-tests.md      # CLI verification logs (LACP state, Nmap, Netcat, Firewall logs)
```

---

## Key Engineering Takeaways
* **High Availability at Layer 2:** Configured active 802.3ad LACP across both the pfSense router uplink and Proxmox hypervisor uplink to eliminate single-cable points of failure and double aggregate link capacity.
* **Zero-Trust East-West Isolation:** Enforced default-deny inter-VLAN rules on pfSense using an `RFC1918` alias, ensuring compromised application workloads cannot pivot laterally into database or home/corporate networks.
* **Repeatable Deployments:** Replaced manual VM setup with declarative Terraform and Ansible workflows, cutting multi-tier server deployment time to under 3 minutes.