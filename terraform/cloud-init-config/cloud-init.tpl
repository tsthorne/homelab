#cloud-config
hostname: ${hostname}
package_reboot_if_required: true
package_update: true
package_upgrade: true
packages:
  - apt:
      - python3
      - qemu-guest-agent
      - python3-pip

runcmd:
  - systemctl enable --now qemu-guest-agent
  - python3 -m pip install --upgrade pip
  - python3 -m pip install six

disable_root: true

users:
%{ for user in users ~}
  - name: ${user.name}
    groups: sudo
    shell: /bin/bash
    sudo: ALL=(ALL) NOPASSWD:ALL
    ssh_authorized_keys:
%{ for key in user.ssh_keys ~}
      - ${key}
%{ endfor ~}
%{ endfor ~}