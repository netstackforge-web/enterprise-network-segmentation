# pfSense CE Firewall & DHCP Configuration Matrix

## 1. Interface & DHCP Scope Allocation (`/26` Subnets)
All three VLANs terminate on the 2-port LACP trunk (`lagg0`). DHCP is enabled on all interfaces to support initial cloud-init VM provisioning and OOBM client access, with `.2`–`.29` reserved for static infrastructure.

| Interface | VLAN Tag | Subnet & Mask | Gateway IP | Reserved Static Pool | Active DHCP Pool |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `CORP_MGT` | `100` | `10.10.100.0/26` | `10.10.100.1` | `10.10.100.2 - .29` | `10.10.100.30 - .60` |
| `PROD_DATA` | `110` | `10.10.110.0/26` | `10.10.110.1` | `10.10.110.2 - .29` | `10.10.110.30 - .60` |
| `PROD_APPS` | `120` | `10.10.120.0/26` | `10.10.120.1` | `10.10.120.2 - .29` | `10.10.120.30 - .60` |

---

## 2. Firewall Aliases
* **`RFC1918_Private` (Network Alias):** `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16` — Used to enforce default-deny east-west isolation between enterprise VLANs and separate home/corporate networks.
* **`DB_Servers` (Host Alias):** `10.10.110.10` (PostgreSQL primary node on `VLAN 110`).
* **`Mgmt_Bastion` (Host Alias):** `10.10.100.10` (Ansible/Terraform control host on `VLAN 100`).

---

## 3. Stateful Inter-VLAN Firewall Rules (Top-Down Evaluation)

### Interface: `CORP_MGT` (`VLAN 100` — `10.10.100.0/26`)

| Order | Action | Protocol | Source | Destination | Port | Description |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | **Pass** | TCP | `Mgmt_Bastion` | `PROD_DATA net` | `22` (SSH) | Allow Ansible/admin SSH to DB tier |
| 2 | **Pass** | TCP | `Mgmt_Bastion` | `PROD_APPS net` | `22` (SSH) | Allow Ansible/admin SSH to Web/App tier |
| 3 | **Pass** | ICMP | `CORP_MGT net` | `RFC1918_Private` | Any | Allow administrative ping diagnostics |
| 4 | **Block** | Any | `CORP_MGT net` | `RFC1918_Private` | Any | Block lateral access to external/home subnets |
| 5 | **Pass** | Any | `CORP_MGT net` | `!RFC1918_Private` | Any | Allow WAN egress for OS/package updates |

### Interface: `PROD_APPS` (`VLAN 120` — `10.10.120.0/26` — Nginx Tier)

| Order | Action | Protocol | Source | Destination | Port | Description |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | **Pass** | TCP | `PROD_APPS net` | `DB_Servers` | `5432` | Allow Nginx/App backend queries to PostgreSQL |
| 2 | **Pass** | TCP/UDP | `PROD_APPS net` | `10.10.120.1` | `53` (DNS) | Allow local DNS resolution via pfSense Unbound |
| 3 | **Block** | Any | `PROD_APPS net` | `RFC1918_Private` | Any | **Zero-Trust:** Block SSH/lateral movement to VLAN 100/110/Home |
| 4 | **Pass** | Any | `PROD_APPS net` | `!RFC1918_Private` | Any | Allow WAN egress for package/container pulls |

### Interface: `PROD_DATA` (`VLAN 110` — `10.10.110.0/26` — PostgreSQL Tier)

| Order | Action | Protocol | Source | Destination | Port | Description |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | **Block** | Any | `PROD_DATA net` | `RFC1918_Private` | Any | **Zero-Trust:** Block all database-initiated internal connections |
| 2 | **Block** | Any | `PROD_DATA net` | `Any` | Any | **Air-Gap Egress:** Zero direct WAN/internet access for DB tier |
