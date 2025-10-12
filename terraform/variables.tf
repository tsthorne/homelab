variable "PM_API_TOKEN_ID" {
  description = "This is set on the command line via the terraform.sh script, using environment vars. TF_VAR_PM_API_TOKEN_ID"
}

variable "PM_API_TOKEN_SECRET" {
  description = "This is set on the command line via the terraform.py script, using environment vars. TF_VAR_PM_API_TOKEN_SECRET"
}

variable "cloud_init_vms" {
  description = "This configures a map of vms of os_type cloud-init"
  type = map(object({
    description     = optional(string)
    name_override   = optional(string)
    target_node     = string
    clone           = string
    cloud_init_file = optional(string)
    cloud_init_additional_config = optional(object({
      hostname = string
    }))
    guest_agent_enabled = optional(bool, true)
    memory              = number
    cpu = object({
      cores = number
    })
    network = object({
      bridge = string
    })
    disks = object({
      scsi = optional(map(object({
        type    = string
        storage = string
        size    = string
        format  = string
      })))
      ide = optional(map(object({
        type    = string
        storage = optional(string)
        size    = optional(string)
        format  = optional(string)
      })))
    })
    ssh_key_filenames = list(string)
    tags              = optional(string)
  }))
}

variable "proxmox_host" {
  description = "Provide the hostname, or IP address of your Proxmox host"
  type        = string
}

variable "ssh_key_filename" {
  description = "Provide the filename of your private SSH key, of which you have ssh-copy-id'd the public key to your Proxmox host. This assumes that the private keys location is in /home/<your username/.ssh/"
  type        = string
}
