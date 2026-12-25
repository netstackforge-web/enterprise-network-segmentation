variable "proxmox_endpoint" {
  description = "Proxmox VE API URL (e.g., https://10.10.100)"
  type        = string
}

variable "proxmox_api_token" {
  description = "Proxmox API token in format 'user@pam!token-id=secret-uuid'"
  type        = string
  sensitive   = true
}

variable "proxmox_node" {
  description = "Target Proxmox VE hypervisor node name"
  type        = string
  default     = "pve-p520"
}

variable "template_vm_id" {
  description = "VM ID of the pre-built Ubuntu/Debian Cloud-Init template"
  type        = number
  default     = 9000
}

variable "storage_pool" {
  description = "Proxmox storage pool for VM disks"
  type        = string
  default     = "local-lvm"
}

variable "ssh_public_key" {
  description = "SSH public key injected via Cloud-Init for Ansible management"
  type        = string
}

variable "enterprise_vms" {
  description = "Multi-tier enterprise VM definitions mapped to VLANs on vmbr3"
  type = map(object({
    vm_id   = number
    vlan_id = number
    ip_cidr = string
    gateway = string
    cores   = number
    memory  = number
    disk_gb = number
    tags    = list(string)
  }))

  default = {
    "mgmt-bastion" = {
      vm_id   = 200
      vlan_id = 100
      ip_cidr = "10.10.100.10/26"
      gateway = "10.10.100.1"
      cores   = 2
      memory  = 2048
      disk_gb = 20
      tags    = ["corp-mgt", "vlan-100", "terraform"]
    }
    "prod-db-01" = {
      vm_id   = 210
      vlan_id = 110
      ip_cidr = "10.10.110.10/26"
      gateway = "10.10.110.1"
      cores   = 2
      memory  = 4096
      disk_gb = 40
      tags    = ["prod-data", "vlan-110", "postgresql", "terraform"]
    }
    "prod-app-01" = {
      vm_id   = 220
      vlan_id = 120
      ip_cidr = "10.10.120.10/26"
      gateway = "10.10.120.1"
      cores   = 2
      memory  = 2048
      disk_gb = 20
      tags    = ["prod-apps", "vlan-120", "nginx", "terraform"]
    }
  }
}
