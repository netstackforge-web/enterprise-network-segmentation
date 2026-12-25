# Network & Security Validation Log

This document records CLI verification outputs confirming Layer 2 LACP link aggregation, Proxmox VE 9.3.1 (Linux Kernel 7.0) bonding, VLAN segmentation, and zero-trust firewall enforcement.

---

## 1. Cisco Catalyst LACP EtherChannel Verification (`Po1` & `Po2`)
**Objective:** Confirm `Po1` (`Gi0/5`–`Gi0/6` to pfSense) and `Po2` (`Gi0/7`–`Gi0/8` to Proxmox P520) are negotiated in active (`P` - bundled) LACP state.

```text
SW-ENT-ACC01# show etherchannel summary
Flags:  D - down        P - bundled in port-channel
        I - stand-alone s - suspended
        H - Hot-standby (LACP only)
        R - Layer3      S - Layer2
        U - in use      N - not in use, no aggregation

Group  Port-channel  Protocol    Ports
------+-------------+-----------+-----------------------------------------------
1      Po1(SU)         LACP      Gi0/5(P)    Gi0/6(P)
2      Po2(SU)         LACP      Gi0/7(P)    Gi0/8(P)
```
**Result:** **PASS** — Both port-channels are active (`SU`) with all member interfaces bundled (`P`).

---

## 2. Hypervisor LACP Bond Verification (Proxmox VE 9.3.1 / Kernel 7.0)
**Objective:** Verify the Linux kernel `802.3ad` bonding driver on `bond0` shows both physical NICs up and sharing the same LACP aggregator ID on Proxmox VE 9.3.1.

```bash
root@pve-p520:~# uname -r && pveversion
7.0.14-30-pve
pve-manager/9.3.1/4cbab754a7da645d (running kernel: 7.0.14-30-pve)

root@pve-p520:~# cat /proc/net/bonding/bond0 | grep -E "Bonding Mode|MII Status|Aggregator ID"
Bonding Mode: IEEE 802.3ad Dynamic link aggregation
MII Status: up
Aggregator ID: 1
MII Status: up
Aggregator ID: 1
```
**Result:** **PASS** — Both physical slave interfaces are active and aggregated under `Aggregator ID: 1` on `vmbr0`.

---

## 3. Authorized Inter-VLAN Traffic Tests
**Objective:** Verify permitted cross-VLAN workflows routed through pfSense (`lagg0`).

### Test 3A: Management (`VLAN 100`) -> Data (`VLAN 110`) & Apps (`VLAN 120`) via SSH
```bash
ansible@mgmt-bastion:~\$ ansible all -i inventory.ini -m ping
10.10.110.10 | SUCCESS => { "changed": false, "ping": "pong" }
10.10.120.10 | SUCCESS => { "changed": false, "ping": "pong" }
```

### Test 3B: Applications (`VLAN 120` Nginx) -> Data (`VLAN 110` PostgreSQL) on TCP `5432`
```bash
ubuntu@nginx-proxy:~\$ nc -zv 10.10.110.10 5432
Connection to 10.10.110.10 5432 port [tcp/postgresql] succeeded!
```
**Result:** **PASS** — Administrative SSH from `VLAN 100` and application database queries from `VLAN 120` to `VLAN 110` succeed.

---

## 4. Unauthorized Traffic & Zero-Trust Isolation Tests
**Objective:** Prove pfSense blocks unauthorized lateral movement and enforces zero WAN egress for `PROD-DATA` (`VLAN 110`).

### Test 4A: Applications (`VLAN 120`) -> Data (`VLAN 110`) on Unauthorized SSH Port (`22`)
```bash
ubuntu@nginx-proxy:~\$ nc -zv -w 3 10.10.110.10 22
nc: connect to 10.10.110.10 port 22 (tcp) failed: Connection timed out
```

### Test 4B: Data (`VLAN 110` PostgreSQL) -> Outbound WAN / Internet Isolation
```bash
postgres@db-server:~\$ ping -c 3 -W 2 1.1.1.1
PING 1.1.1.1 (1.1.1.1) 56(84) bytes of data.
--- 1.1.1.1 ping statistics ---
3 packets transmitted, 0 received, 100% packet loss
```

### Test 4C: Enterprise Lab (`VLAN 120`) -> Isolated Home/Corporate Subnet Isolation
```bash
ubuntu@nginx-proxy:~\$ ping -c 3 -W 2 <HOME_LAB_GATEWAY_IP>
3 packets transmitted, 0 received, 100% packet loss
```
**Result:** **PASS** — Unauthorized SSH lateral movement, database WAN egress, and cross-environment routing are blocked.
