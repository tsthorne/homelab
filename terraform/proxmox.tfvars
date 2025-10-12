
proxmox_host     = "192.168.191.10"
ssh_key_filename = "tthorne.key"

cloud_init_vms = {
  "k3s-master-node-01" = {
    target_node = "pve-01"
    clone       = "ubuntu-cloud-init"
    memory      = 4096
    cpu = {
      cores = 4
    }
    disks = {
      scsi = {
        scsi0 = {
          type    = "disk"
          storage = "local-lvm"
          size    = "50G"
          format  = "raw"
        }
      }
      ide = {
        ide0 = {
          type    = "cloudinit"
          storage = "local-lvm"
        }
      }
    }
    network = {
      bridge = "vmbr0"
    }
    ssh_key_filenames = ["tthorne"]
    tags              = "terraform,k3s,master"
  },

  "k3s-worker-node-01" = {
    target_node = "pve-01"
    clone       = "ubuntu-cloud-init"
    memory      = 16384
    cpu = {
      cores = 8
    }
    disks = {
      scsi = {
        scsi0 = {
          type    = "disk"
          storage = "local-lvm"
          size    = "50G"
          format  = "raw"
        }
      }
      ide = {
        ide0 = {
          type    = "cloudinit"
          storage = "local-lvm"
          format  = "raw"
        }
      }
    }
    network = {
      bridge = "vmbr0"
    }
    ssh_key_filenames = ["tthorne"]
    tags              = "terraform,k3s,worker"
  }
}

