output "provisioned_vms" {
  description = "Summary of provisioned enterprise VMs and their VLAN assignments"
  value = {
    for name, vm in proxmox_virtual_environment_vm.enterprise_tier : name => {
      vm_id   = vm.vm_id
      vlan_id = var.enterprise_vms[name].vlan_id
      ip      = var.enterprise_vms[name].ip_cidr
    }
  }
}
