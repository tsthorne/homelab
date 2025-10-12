
resource "local_file" "cloud-init-config-files" {
  for_each = local.cloud_init_config_per_vm
  filename = "${path.module}/cloud-init-config/${each.key}.yaml"
  content = templatefile(
    "${path.module}/cloud-init-config/cloud-init.tpl",
    {
      users = [
        {
          name     = "tom"
          ssh_keys = each.value.ssh_keys
        },
        {
          name     = "ansible"
          ssh_keys = each.value.ssh_keys
        }
      ]
      hostname = each.value.cloud_init_additional_config.hostname
    }
  )
}

# Uses terraform's to trasnfer the cloud-init-config files over SSH
resource "null_resource" "cloud-init-files-to-proxmox" {
  for_each   = local.cloud_init_config_per_vm
  depends_on = [local_file.cloud-init-config-files]

  triggers = {
    for key, file in local_file.cloud-init-config-files :
    key => md5(file.content)
  }

  # Connection details to proxmox host
  connection {
    type        = "ssh"
    user        = "root"
    private_key = file("~/.ssh/${var.ssh_key_filename}")
    host        = var.proxmox_host
  }

  # Remote-exec provisioner to copy local file to proxmox host
  provisioner "file" {
    source      = local_file.cloud-init-config-files[each.key].filename
    destination = "/var/lib/vz/snippets/${each.key}.yaml"
  }
}

# Provisions the cloud-init VMs in Proxmox
resource "proxmox_vm_qemu" "cloud-init-vm" {
  depends_on  = [null_resource.cloud-init-files-to-proxmox]
  for_each    = var.cloud_init_vms
  name        = each.value.name_override != null ? each.value.name_override : each.key
  description = each.value.description != null ? each.value.description : each.key
  target_node = each.value.target_node
  clone       = each.value.clone
  cicustom    = each.value.cloud_init_file != null ? "user=local:snippets/${each.value.cloud_init_file}" : "user=local:snippets/${each.key}.yaml"
  memory      = each.value.memory

  cpu {
    cores = each.value.cpu.cores
  }

  network {
    id     = try(each.value.network.id, 0)
    model  = try(each.value.model, "virtio")
    bridge = try(each.value.network.bridge, "vmbr0")
  }

  vga {
    type = try(each.value.vga, "serial0")
  }

  serial {
    id   = try(each.value.serial.id, 0)
    type = try(each.value.serial.type, "socket")
  }

  dynamic "disk" {
    for_each = { for key, value in local.vms_with_disks_slots : "${value.key}-${value.slot}" => value if value.key == each.key }
    content {
      type    = try(disk.value.type, null)
      slot    = try(disk.value.slot, null)
      storage = try(disk.value.storage, null)
      size    = try(disk.value.size, null)
      format  = try(disk.value.format, null)
    }
  }

  ipconfig0     = try(each.value.ipconfig0, "ip=dhcp")
  os_type       = try(each.value.os_type, "cloud-init")
  full_clone    = try(each.value.full_clone, true)
  scsihw        = try(each.value.scsihw, "virtio-scsi-pci")
  boot          = try(each.value.boot, "order=scsi0")
  agent         = each.value.guest_agent_enabled ? 1 : 0
  agent_timeout = try(each.value.agent_timeout, 60)
  onboot        = try(each.value.onboot, true)
  tags          = try(each.value.tags, "")

  # This exists to ignore the constant updating of cloud-init from "raw" to null
  lifecycle {
    ignore_changes = [
      disk[1].format
    ]
  }
}
