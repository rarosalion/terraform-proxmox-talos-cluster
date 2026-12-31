resource "proxmox_virtual_environment_vm" "worker" {
  for_each = local.workers

  lifecycle {
    ignore_changes = [
      disk[0].file_id,
      node_name
    ]

    precondition {
      condition     = var.controlplane.count < var.worker.specs.ip_offset
      error_message = "The number of controlplane nodes (${var.controlplane.count}) must be less than the worker IP offset (${var.worker.specs.ip_offset}) to leave room for the HA VIP and prevent collisions."
    }
  }

  node_name = each.value.node
  name      = each.key
  description = templatefile("${path.module}/templates/description.tftpl", {
    cluster_name = var.cluster.name,
    node_name    = each.key
    subnet       = "${each.value.ip_address}/${each.value.subnet}"
    gateway      = var.network.gateway
    cpu          = each.value.cpu
    memory       = each.value.memory
    disk         = each.value.disk
    proxmox_node = each.value.node
  })
  tags          = each.value.tags
  vm_id         = each.value.vm_id
  machine       = "q35"
  scsi_hardware = "virtio-scsi-single"
  bios          = "seabios"

  agent {
    enabled = true
  }

  cpu {
    cores = each.value.cpu
    type  = var.cluster.cpu_type
  }

  memory {
    dedicated = each.value.memory
  }

  network_device {
    bridge  = each.value.bridge
    vlan_id = each.value.vlan_id
  }

  dynamic network_device {
    for_each = var.worker.overrides[each.key].additional_networks

    content {
      bridge = network_device.value.bridge
      vlan_id = network_device.value.vlan_id
    }
  }

  disk {
    datastore_id = each.value.datastore
    interface    = "scsi0"
    iothread     = true
    cache        = "writethrough"
    discard      = "on"
    ssd          = each.value.ssd_emulation
    file_format  = "raw"
    size         = each.value.disk
    file_id      = proxmox_download_file.this.id
  }

  boot_order = ["scsi0"]

  operating_system {
    type = "l26" # Linux Kernel 2.6 - 6.X.
  }

  # Add options to help proxmox-csi plugin identify hosts (if used)
  # See:
  #  - https://cloudinit.readthedocs.io/en/latest/reference/datasources/nocloud.html#dmi-specific-kernel-command-line
  #  - https://github.com/sergelogvinov/proxmox-csi-plugin/blob/main/docs/options-node.md
  smbios {
    serial = "h=${each.key};i=${each.value.vm_id}"
  }

  initialization {
    datastore_id = each.value.datastore

    dns {
      servers = var.network.dns_servers
    }

    ip_config {
      ipv4 {
        address = "${each.value.ip_address}/${each.value.subnet}"
        gateway = each.value.gateway
      }
    }

    dynamic ip_config {
      for_each = var.worker.overrides[each.key].additional_networks

      content {
        ipv4 {
          address = ip_config.value.ip_address
        }
      }
    }


  }

}