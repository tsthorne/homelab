output "vm_ip_addresses" {
  value = { for key, value in var.cloud_init_vms :
    key => proxmox_vm_qemu.cloud-init-vm[key].default_ipv4_address
  }
}
