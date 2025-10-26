provider "proxmox" {
  endpoint  = var.proxmox_endpoint
  insecure  = true
  api_token = var.api_token

  ssh {
    agent    = true
    username = "terraform"

    node {
      name    = "proxmox"
      address = "proxmox"
      port    = 22
    }
  }
}

module "k3s_server_03_cloudinit" {
  source           = "./modules/cloudinit"
  hostname         = "k3s-server-03"
  addresses        = ["10.13.37.12"]
  node_name        = var.node_name
  proxmox_endpoint = var.proxmox_endpoint
  api_token        = var.api_token
}

resource "proxmox_virtual_environment_download_file" "opensusemicroos_cloudinit" {
  content_type = "import"
  datastore_id = "local"
  node_name    = var.node_name
  file_name    = "openSUSE-MicroOS.x86_64-ContainerHost-OpenStack-Cloud.qcow2"
  url          = "https://download.opensuse.org/tumbleweed/appliances/openSUSE-MicroOS.x86_64-ContainerHost-OpenStack-Cloud.qcow2"
}

resource "proxmox_virtual_environment_vm" "microos_template_cloudinit" {
  vm_id     = 1000
  name      = "microos-template-cloudinit"
  node_name = var.node_name

  template = true
  started  = false

  bios = "seabios"

  cpu {
    cores = 2
    type  = "host"
  }

  memory {
    dedicated = 2048
  }

  scsi_hardware = "virtio-scsi-single"

  disk {
    datastore_id = "local-zfs"
    import_from  = proxmox_virtual_environment_download_file.opensusemicroos_cloudinit.id
    interface    = "scsi0"
    iothread     = true
    discard      = "on"
    size         = 24
  }

  boot_order = ["scsi0"]

  network_device {
    bridge   = "vmbr1"
    firewall = true
  }

  initialization {
    datastore_id = "local-zfs"
    ip_config {
      ipv4 {
        address = "dhcp"
      }
    }
  }

  agent {
    enabled = true
  }
}

resource "proxmox_virtual_environment_vm" "k3s_server_template" {
  vm_id     = 2000
  node_name = var.node_name
  name      = "microos-k3s-server-template"
  started   = false
  template  = true

  clone {
    full  = true
    vm_id = proxmox_virtual_environment_vm.microos_template_cloudinit.id
  }

  cpu {
    cores = 2
    type  = "host"
  }

  memory {
    dedicated = 4096
  }
}

resource "proxmox_virtual_environment_vm" "k3s_agent_template" {
  vm_id     = 3000
  node_name = var.node_name
  name      = "microos-k3s-agent-template"
  started   = false
  template  = true

  clone {
    full  = true
    vm_id = proxmox_virtual_environment_vm.microos_template_cloudinit.id
  }

  cpu {
    cores = 4
    type  = "host"
  }

  disk {
    datastore_id = "local-zfs"
    interface    = "scsi1"
    iothread     = true
    discard      = "on"
    size         = 95
  }

  memory {
    dedicated = 13312
  }
}

resource "proxmox_virtual_environment_vm" "k3s_server_03" {
  vm_id     = 103
  node_name = var.node_name
  name      = "k3s-server-03"
  started   = true

  clone {
    full  = true
    vm_id = proxmox_virtual_environment_vm.k3s_server_template.id
  }

  initialization {
    datastore_id         = "local-zfs"
    user_data_file_id    = module.k3s_server_03_cloudinit.user_data_file_id
    network_data_file_id = module.k3s_server_03_cloudinit.network_data_file_id
  }

  agent {
    enabled = true
  }
}
