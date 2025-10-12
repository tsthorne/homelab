## Homelab

This is my Homelab's configuration, when I can I like to hobby homelab it's a bit of a "busman's" holiday considering I work it IT as an Engineer. But it helps me keep my skills sharp and learn new things in the comfort of my own home!

I am currently running a Proxmox host to provision my underlying Virtual Machines, whilst making use of "cloud-init" to automate the booting process of my Virtual Machines, of which I currently use Ubuntu 24.04 LTS server. I am making use of Terraform and Ansible to achieve this in an automated fashion, and you can do the same using this repository if you're looking for something to help you get started with your Homelab.

I have plans to evolve this Repository, so follow it to your heart's content. I'll be building a K3s cluster, with self-hosted CI/CD, GitOps, Observability stack and many other common cloud-native tooling.

---

### How to use this Repository:

As of the writing of this guide I am using **Proxmox version 9.0**.

#### Prequisites:

- A USB stick to format for ISO images, to be used to boot Proxmox from. You will not need a Proxmox License, this is entirely optional. If you are on Windows a recommended tool to create a bootable USB is `etcher` as per Proxmox's [install guide](https://pve.proxmox.com/pve-docs/chapter-pve-installation.html#_instructions_for_windows).
- A wired connection to a PC you are using for your Proxmox host. WiFi isn't really compatible or trivial to use with Proxmox, so bare that in mind before you get started.
- A PC to install Proxmox on, you can do so following their documentation [here](https://www.proxmox.com/en/products/proxmox-virtual-environment/get-started).
- SSH Key(s) on your local host, depending on how granular you want to be when SSH'ing to Proxmox, or it's Virtual Machine(s).
  - If you are unfamiliary with SSH, you will need to use the commands `ssh-keygen` to generate your key(s), and `ssh-copy-id` to move the public key across.
- Git to clone this repository down to your development local machine, you can download this [here](https://git-scm.com/downloads).
- Python to make use of the scripts in the Python directory, and as a dependency of Ansible, you can download this [here](https://www.python.org/downloads/).
- Ansible to configure the underlying Proxmox host, and create a cloud-init template for Terraform to use, instuction on how to install are [here](https://docs.ansible.com/ansible/latest/installation_guide/intro_installation.html).
- Docker-desktop to make use of `kubectl`. You can download this [here](https://docs.docker.com/desktop/setup/install/windows-install/).
- Terraform to provision our cloud-init Virtual Machines, you can download this [here](https://developer.hashicorp.com/terraform/install).

#### Getting Started:

Assuming you have completed the _prerequisites_ listed above, and you now have a Proxmox host ready to go this section will talk you through how I got to Terraform'ing Proxmox VMs and being able to connect to them via SSH. If you haven't gotten to this stage, and you're stuggling - stay calm, there's a fantastic YouTube channel called `Learn Linux TV` and he's got a great playlist on Proxmox right [here](https://www.youtube.com/playlist?list=PLT98CRl2KxKHnlbYhtABg6cF50bYa8Ulo). _Take your time, watch it and see how you go_.

</details>
<summary><strong>Example of my File structure:</strong></summary>

Because I am making use of `.gitignore` to prevent the commit of potentially sensitive information, mainly held as `environment variables` in `.env` files I have chosed to show you what my full file structure looks like locally, so you can emulate it.

```
.
└── homelab/
    ├── ansible/
    │   ├── inventory.ini
    │   ├── inventory.yaml
    │   └── proxmox-bootstrap.yaml
    ├── python/
    │   └── terraform.py
    ├── terraform
    ├── .terraform/
    │   └── ...
    ├── cloud-init-config/
    │   ├── cloud-init.tpl
    │   ├── <some-host-name>.yaml
    │   └── ...
    ├── .env
    ├── terraform.lock.hcl
    ├── terraform.tfstate.lock.info
    ├── data.tf
    ├── locals.tf
    ├── main.tf
    ├── outputs.tf
    ├── provider.tf
    ├── proxmox.tfvars
    └── terraform.
```

</details>

---

<h4 id="Using Ansible to configure a cloud-init template">Using Ansible to configure a cloud-init template</h4>

Before we can use Ansible we need to pass a few things, I provide the `root` user's password as an `ENVIROMENT_VARIABLE` which is read is on line `47` of the `proxmox-bootstrap.yaml` playbook.

To set the environment variable yourself, you can use `[System.Environment]::SetEnvironmentVariable("PROXMOX_PASSWORD", "<password>", "User")` if you are in a Windows Powershell terminal, then re-open a terminal. To verify this use `Get-ChildItem Env: | Select-String "PROXMOX_PASSWORD"`.

Alternatively, you can use `export PROXMOX_PASSWORD=<password>` if you are using a Linux Terminal, or emulating one through Windows Linux Subsystem. This won't actually persist the Environment variable, if you'd like to do that you can use `echo 'export PROXMOX_PASSWORD="<password>"' >> ~/.bashrc` followed by a config reload with `source ~/.bashrc`. To verify this use `printenv | grep PROXMOX_PASSWORD`

Within the `inventory.ini` lets supply our proxmox host's IP or hostname. If the latter doesn't mean anything to you, lets just use the IP address, if it does I assume you know how to set that up on both your local machine's side and Proxmox's. If you haven't set a **Static IP address** on your Router, or you can't do so you'll have to keep updating this value as the DHCP lease on your Proxmox Hosts's IP expires. If you have set a Static IP, you obviously know it, if you didn't and you chose DHCP well Proxmox gave you your IP at the time of install, change the value of `ansible_host` accordingly.

Next we configure the `inventory.yaml` file with some variables, once again update the `ansible_host` value for the proxmox host, keep the `ansible_user` as **root** (unfortunately, I couldn't make this work as another user - I did try.) and then provide the path to your private key file in `~/.ssh/` ensuring that your public key has been copied over. Next we need to provide the cloud-init image's URL, for me I used an Ubuntu image, you can find the latest from [here](https://cloud-images.ubuntu.com/releases/). Cut the image name from the end of the URL and provide it as `image_name` in the var below, and finally provide the `proxmox_host` var with our Proxmox host's IP address.

Finally, we can run the `proxmox-bootstrap.yaml` playbook, change to the `ansible` directory and use `ansible-playbook proxmox-bootstrap.yaml -i inventory.yaml` or use a relative path from your working directory. Once this script has completed, check your Proxmox Web UI and see if you have a VM template with the id `9000` and name `cloud-init-template` if you do, you are ready to move on to the next step!

---

#### Using Terraform to configure `n` number of Virtual Machines:

Change in to the `terraform` directory, we need to create and configure a `.env` file, with the following environment variables:

- `TF_VAR_PM_API_TOKEN_ID="terraform@pve!terraform-proxmox"`
- `TF_VAR_PM_API_TOKEN_SECRET="<INSERT SECRET HERE>"`

These are injected into your Shell environment via the python script `terraform.py` and picked up by Terraform in the variables, before being pass to configure the Proxmox provider. The values for both of the above can be configured within the Proxmox UI, to do so:

1. Go to the Proxmox Web UI
2. Go to `Datacenter`
3. Go to `Users` -> `Add` -> `Username` = "terraform" -> `Realm` = "Proxmox VE authentication" -> `Add`.
4. Go to `API Tokens` -> `Add` -> `User` = "terraform@pve" -> `Token ID` = "terraform-proxmox" -> `OK`.
5. Save the secret value in the `.env` file you just made, for the variable `TF_VAR_PM_API_TOKEN_SECRET`.
6. Enable `Snippets` for the cloud-init files, go to `Datacenter` -> `Storage` -> `local` -> `Edit` -> `Content` (dropdown) -> `Snippets` -> `OK`.

Next we can configure the actual Virtual Machine(s) themselves, via the `proxmox.tfvars` file. There are a few variables we need to set:

1. `PM_API_TOKEN_ID` has already been set, it's read in from the corresponding Environment variable.
2. `PM_API_TOKEN_SECRET` the same as above.
3. `proxmox_host` provide the IP address or hostname of your Proxmox host.
4. `ssh_key_filesname` provide the private key filename of the corresponding public key that you copied across to your Proxmox host.

Finally `cloud_init_vms` is a much more intimidating variable to configure, it is a map of objects, so we can provide as many hosts in here as we'd like with unique configuration. Here is a simple guide on using this:

```
cloud_init_vms = {

 # A note on the keys (vm_1, vm_2) these will be used as the name(s) and hostname(s) of your VM.
 # You can provide overrides to the name via the name_override key within the object, if you like or hostname via hostname within cloud_init_additional_config.

 # I will show vm_1 with a minimal config
 vm_1 = {
  target_node = "pve-01" # This is the name of your Proxmox node within the Proxmox UI. Beneath "Datacenter".
  clone = "ubuntu-cloud-init" # This is the name of your Proxmox VM template
  memory = "4092" # This is the Mebibyte value for your VMs memory
  cpu = {
    cores = "4" # The number of vCPU cores for your VM
  }
  disks = {
    scsi = {
      scsi0 = { # This is the boot disk which contains your image ISO
        type    = "disk"
        storage = "local-lvm"
        size    = "50G"
        format  = "raw"
      }
    }
    ide = {
      ide0 = { # This is the cloud-init disk
        type    = "cloudinit"
        storage = "local-lvm"
      }
    }
  }
  network = {
    bridge = "vmbr0" # If you have two NICs, and you are splitting control and data plane you may want this to be vmbr1.
  }
  ssh_key_filenames = ["tom"] # Provide a list of ssh key filenames to add to the authorized keys of your VMs
  tags              = "terraform"
 },

  # Full config options example
 vm_2 = {
  description = "This is a K3s worker node"
  name_override = "k3s-worker-node-01"
  target_node = "pve-01"
  clone = "cloud-init-template"
  cloud_init_file = "cloud-init-config.yaml" # This prevents auto-generation of config files per VM.
  cloud_init_additional_config = {
    hostname = "k3s-worker-node-01"
  }
  guest_agent_enabled = true # This defaults to true, without it the qemu agent isn't enabled, and you wont see the IP of the VM.
  memory = "4092" # This is the Mebibyte value for your VMs memory
  cpu = {
    cores = "4" # The number of vCPU cores for your VM
  }
  disks = {
    scsi = {
      scsi0 = { # This is the boot disk which contains your image ISO
        type    = "disk"
        storage = "local-lvm"
        size    = "50G"
        format  = "raw"
      }
    }
    ide = {
      ide0 = { # This is the cloud-init disk
        type    = "cloudinit"
        storage = "local-lvm"
      }
    }
  }
  network = {
    bridge = "vmbr0" # If you have two NICs, and you are splitting control and data plane you may want this to be vmbr1.
  }
  ssh_key_filenames = ["tom"] # Provide a list of ssh key filenames to add to the authorized keys of your VMs
  tags              = "terraform"
 }
}
```

We are now ready to apply our configuration, to do so you can either run through all of the terraform commands (making sure you have set the `env vars`) or you can use the helper script `terraform.py` which accepts the optional inputs `plan-only` or `destroy` for now a simple `python3 ../python/terraform.py` from the `terraform` directory will suffice. If you are happy with the output of the `plan` then accept the option to `apply`.

Wait for your VMs to spin-up in Proxmox, and confirm they each have an IP address in the summary section, these will also be output by Terraform in a `key:value` pair, where the key is the hostname, and value is the IP address.

You can use these to update your `/etc/hosts` file so we can refer to our K3s Nodes by their respective hostname.

---

#### Using Ansible to configure a Master and Worker Node in K3s:

Firstly, update the `inventory.yaml` file in the `ansible` directory, it will need to include configuration for your master and worker nodes. This will also need an IP address for the master included in the worker's vars, so that it can grab the token file from the correct host.

Next within the ansible directory, we can run `ansible-playbook k3s-setup.yaml -i inventory.yaml` this will complete the following:

- Configure a Control plane Node on the Master
- Configure a Worker Node on the Worker
  - This includes pointing it to the Control Plane's API endpoint (`<Master_IP:6443>`)
  - This includes joining the Worker Node to the Control Plane via the Master Node's token
- Pulls the kubeconfig file for K3s from the Master Node

Edit your environment variable for `$KUBECONFIG` to include the standard path, and new path `KUBECONFIG=$HOME/.kube/config:$HOME/.kube/k3s.yaml`. For examples on how to set environment variables, please go to <a href="#Using Ansible to configure a cloud-init template">Using Ansible to configure a cloud-init template</a>. Following this, make sure to reload your terminal to load your changes.

You can confirm that you have achieve this using `kubectl config view --merge` which will combine both configs in the path, there is one last tweak we can make as well. Edit the `k3s.yaml` in your editor of choice, update the following:

```
apiVersion: v1
clusters:
- cluster:
    certificate-authority-data: REDACTED
    server: https://k3s-master-node-01:6443
  name: k3s <--- change from default to k3s
contexts:
- context:
    cluster: k3s <--- change from default to k3s
    user: default
  name: k3s <--- change from default to k3s
current-context: k3s <--- change from default to k3s
kind: Config
preferences: {}
users:
- name: default
  user:
    client-certificate-data: REDACTED
    client-key-data: REDACTED

```

Now when you use `kubectl config get-contexts` you should see something like:

```
❯ kubectl config get-contexts
CURRENT   NAME             CLUSTER          AUTHINFO         NAMESPACE
          docker-desktop   docker-desktop   docker-desktop
*         k3s              k3s              default
```

And you can switch to use this context, using `kubectl config use-context k3s` followed by a `kubectl get nodes` for the output:

```
❯ kubectl get nodes
NAME                 STATUS   ROLES                  AGE   VERSION
k3s-master-node-01   Ready    control-plane,master   95m   v1.33.5+k3s1
k3s-worker-node-01   Ready    <none>                 81m   v1.33.5+k3s1
```

And there we have it, a K3s cluster set-up and ready to play with.
