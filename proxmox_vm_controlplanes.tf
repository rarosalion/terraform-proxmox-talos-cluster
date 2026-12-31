resource "proxmox_virtual_environment_vm" "controlplane" {
  for_each = local.controlplanes

  lifecycle {
    ignore_changes = [
      disk[0].file_id,
      node_name
    ]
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
    for_each = var.controlplane.overrides[each.key].additional_networks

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
  }
}
