# Proxmox VE Hypervisor Network Configuration (`bond0` & `vmbr0`)

## Overview & Hardware Architecture
This document details the Linux kernel network bonding and VLAN-aware bridge configuration on the **Lenovo ThinkStation P520** hypervisor running **Proxmox VE 9.3.1 (Linux Kernel 7.0)**.

To maintain strict physical and Layer 2 isolation between the host management/home lab network (`vmbr0` / 10GbE SFP+) and the simulated multi-tier enterprise environment, this lab uses a dedicated **Intel 82576 Dual-Port 1GbE PCIe NIC** (`igb` driver) aggregated via **IEEE 802.3ad (LACP)** into `bond0` and attached to a VLAN-aware bridge (`vmbr0`).

* **Physical NIC:** Intel 82576 Dual-Port Gigabit Adapter (`igb` kernel driver)
* **Switch Uplink:** Cisco Catalyst `Port-channel2` (`Gi0/7` & `Gi0/8` in `mode active`)
* **Bridge Isolation:** `vmbr0` has **no IP address assigned** on the Proxmox host, preventing the hypervisor management plane from being exposed to enterprise guest VLANs.

---

## `/etc/network/interfaces` Configuration Snippet

```text
# =====================================================================
# Enterprise Lab Dedicated LACP Bond & VLAN-Aware Bridge
# Hardware: Intel 82576 Dual-Port 1GbE NIC -> Cisco Catalyst Po2
# =====================================================================

auto enp2s0f0
iface enp2s0f0 inet manual
# Intel 82576 Port 1 -> Cisco Gi0/7 (LACP-2 Member)

auto enp3s0f1
iface enp4s0f1 inet manual
# Intel 82576 Port 2 -> Cisco Gi0/8 (LACP-2 Member)

auto bond0
iface bond0 inet manual
    bond-slaves enp4s0f0 enp2s0f0
    bond-miimon 100
    bond-mode 802.3ad
    bond-xmit-hash-policy layer3+4
    mtu 1500
# 2Gbps Aggregate LACP Trunk (802.3ad Active)

auto vmbr0
iface vmbr0 inet manual
    bridge-ports bond0
    bridge-stp off
    bridge-fd 0
    bridge-vlan-aware yes
    bridge-vids 100 110 120
    mtu 1500
# VLAN-Aware Bridge for Enterprise Tiers (No Host IP for Plane Isolation)
```

---

## Guest VM / Container VLAN Tagging Matrix
When provisioning VMs or LXC containers manually or via Terraform, attach virtual NICs (`net0`) to **`vmbr0`** and assign the corresponding 802.1Q VLAN tag:

| Tier Name | VLAN Tag | Bridge | Subnet (`/26`) | Target Guest Workload |
| :--- | :--- | :--- | :--- | :--- |
| **`CORP-MGT`** | `100` | `vmbr0` | `10.10.100.0/26` | Ansible & Terraform Bastion Host (`10.10.100.10`) |
| **`PROD-DATA`** | `110` | `vmbr0` | `10.10.110.0/26` | PostgreSQL Database Server (`10.10.110.10`) |
| **`PROD-APPS`** | `120` | `vmbr0` | `10.10.120.0/26` | Nginx Reverse Proxy Server (`10.10.120.10`) |

---

## Deployment & Verification Commands (Proxmox VE 9.3.1)

1. **Identify new Intel 82576 interface names & driver binding:**
   ```bash
   ip -br link
   ethtool -i enp2s0f0 | grep driver
   # Expected output: driver: igb
   ```

2. **Apply network configuration cleanly without rebooting (`ifupdown2`):**
   ```bash
   ifreload -a
   ```

3. **Verify LACP partner negotiation and VLAN filtering:**
   ```bash
   cat /proc/net/bonding/bond0
   bridge vlan show dev vmbr0
   ```
