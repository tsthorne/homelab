locals {
  # This builds in individual configuration to the cloud-init file, so far this only inlcludes hostname.
  cloud_init_config_per_vm = {
    for key, value in var.cloud_init_vms : key => {
      cloud_init_additional_config = {
        hostname = try(value.cloud_init_additional_config.hostname, key)
      }
      ssh_keys = [for filename in value.ssh_key_filenames : trimspace(replace(file("~/.ssh/${filename}.key.pub"), "\n", ""))]
    } if value.cloud_init_file == null
  }

  # This flattens and builds a slot into the vm configuration on your behalf, as the config is nested.
  vms_with_disks_slots = flatten([for key, value in var.cloud_init_vms : [
    for disk_key, disk in value.disks : [
      for slot_key, slot in disk : {
        key     = key
        type    = slot.type
        storage = slot.storage
        size    = slot.size
        slot    = slot_key
      }
    ]
  ]])
}
