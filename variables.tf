variable "cluster" {
  description = "Cluster configuration"
  type = object({
    name                  = string                       # The name of the cluster
    config_patches        = optional(list(string), [])   # List of configuration patches to apply to the Talos machine configuration
    template_config_patch = optional(string, null)       # A string that will be expanded providing additional (potentially per-host) patches
    node                  = string                       # Default node to deploy the vms on
    datastore             = string                       # Default datastore to deploy the vms on
    vm_base_id            = number                       # The first VM ID for Proxmox VMs, with subsequent IDs counted up from it
    install_disk          = optional(string, "/dev/sda") # The disk to install Talos on
    ip_base_offset        = optional(number, 10)         # Offset for IP addresses of the cluster nodes
    ha_vip                = optional(string, null)       # HA VIP address for the cluster (automatically enabled when multiple controlplanes are configured)
    ha_vip_interface      = optional(string, "eth0")     # Network interface to bind the HA VIP to (defaults to eth0)
    cpu_type              = optional(string, "host")     # QEMU CPU type for controlplane and worker VMs. "host" gives the best performance but can only live-migrate between identical physical CPUs - use a named baseline model (e.g. "SandyBridge") if nodes need to migrate across mixed hardware.
  })

  validation {
    condition     = can(regex("^[a-zA-Z0-9-]+$", var.cluster.name))
    error_message = "The cluster_name must only contain letters, numbers, and dashes (-)."
  }
}

variable "controlplane" {
  description = "Specification of controlplane nodes"
  type = object({
    count = number
    specs = object({
      cpu    = number
      memory = number
      disk   = number
      ssd_emulation = optional(bool, true) # Present the disk to the guest as an SSD; turn off for HDD-backed datastores
    })
    overrides = optional(map(object({
      datastore    = optional(string, null)
      vm_id        = optional(number, null)
      node         = optional(string, null)
      cpu          = optional(number, null)
      memory       = optional(number, null)
      disk         = optional(number, null)
      install_disk = optional(string, null)
      tags         = optional(list(string), []) # Extra Proxmox tags for this node, added alongside the cluster name tag
      network = optional(object({
        ip_address = string
        cidr       = string
        gateway    = string
        vlan_id    = optional(number, null)
        bridge     = optional(string, null)
      }), null)
      additional_networks = optional(list(object({
        bridge     = optional(string, null)
        ip_address = string
        vlan_id    = optional(number, null)
      })), [])
    })), {})
  })
}

variable "image" {
  description = "Variable to define the image configuration for Talos machines"
  type = object({
    version           = string
    extensions        = list(string)
    factory_url       = optional(string, "https://factory.talos.dev")
    arch              = optional(string, "amd64")
    platform          = optional(string, "nocloud")
    proxmox_datastore = optional(string, "local")
  })
}

variable "config_talos_version" {
  description = "Talos version contract used to generate the machine configuration. Defaults to image.version. Set it to an older release to keep generating the legacy single-document config (for example when v1alpha1 patches conflict with the documents newer Talos releases generate) while still installing image.version."
  type        = string
  default     = null
}

variable "network" {
  description = "Network configuration for nodes"
  type = object({
    bridge      = optional(string, "vmbr0") # The bridge to use for the network interface
    cidr        = string
    gateway     = string
    dns_servers = list(string)
    vlan_id     = optional(number, null)
  })
}

variable "worker" {
  description = "Specification of worker nodes"
  type = object({
    count = number
    specs = object({
      ip_offset = optional(number, 10) # Offset for IP addresses of worker nodes
      cpu       = number
      memory    = number
      disk      = number
      ssd_emulation = optional(bool, true) # Present the disk to the guest as an SSD; turn off for HDD-backed datastores
    })
    overrides = optional(map(object({
      datastore    = optional(string, null)
      vm_id        = optional(number, null)
      node         = optional(string, null)
      cpu          = optional(number, null)
      memory       = optional(number, null)
      disk         = optional(number, null)
      install_disk = optional(string, null)
      tags         = optional(list(string), []) # Extra Proxmox tags for this node, added alongside the cluster name tag
      network = optional(object({
        ip_address = string
        cidr       = string
        gateway    = string
        vlan_id    = optional(number, null)
        bridge     = optional(string, null)
      }), null)
      additional_networks = optional(list(object({
        bridge     = optional(string, null)
        ip_address = string
        vlan_id    = optional(number, null)
      })), [])
    })), {})
  })
}

