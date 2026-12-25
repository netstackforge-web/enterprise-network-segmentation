resource "proxmox_virtual_environment_vm" "enterprise_tier" {
  for_each = var.enterprise_vms

  name        = each.key
  description = "Managed by Terraform - Enterprise Segmentation Lab (${each.key})"
  node_name   = var.proxmox_node
  vm_id       = each.value.vm_id
  tags        = each.value.tags
  on_boot     = true

  clone {
    vm_id = var.template_vm_id
    full  = true
  }

  agent {
    enabled = true
  }

  cpu {
    cores = each.value.cores
    type  = "x86-64-v2-AES"
  }

  memory {
    dedicated = each.value.memory
  }

  disk {
    datastore_id = var.storage_pool
    interface    = "scsi0"
    size         = each.value.disk_gb
    discard      = "on"
    ssd          = true
  }

  # Dedicated Enterprise VLAN-Aware Bridge (vmbr0 -> bond0 -> Cisco Po2)
  network_device {
    bridge   = "vmbr0"
    vlan_id  = each.value.vlan_id
    model    = "virtio"
    firewall = true
  }

  initialization {
    ip_config {
      ipv4 {
        address = each.value.ip_cidr
        gateway = each.value.gateway
      }
    }

    dns {
      servers = [each.value.gateway, "1.1.1.1"]
    }

    user_account {
      username = "ansible"
      keys     = [trimspace(var.ssh_public_key)]
    }
  }
}
