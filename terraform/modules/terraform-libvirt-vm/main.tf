# ref: https://github.com/dmacvicar/terraform-provider-libvirt/blob/main/examples/two_vms_with_cloudinit.tf

# node_base is created once for all nodes to read 
# (each node_name will have 1 base, 
# so each node_name needs to be unique across different installs)
# i.e base-ubuntu for nodes ubuntu0, ubuntu1... 
#     base-rhel   for nodes rhel0, rhel1
resource "libvirt_volume" "node_base" {
  name   = "base-${var.node_name}"
  pool   = var.base_image_pool
  target = {
    format = {
      type = var.base_image_type
    }
  }

  create = {
    content = {
      url = var.base_image
    }
  }
}

# Create boot disk for each vm (uses base image as backing store)
resource "libvirt_volume" "vol_disk" {
  count  = var.node_count
  name   = "${var.node_name}${count.index}-disk.qcow2"
  pool   = "default"
  target = {
    format = {
      type = "qcow2"
    }
  }

  capacity = var.node_vol_disk_size

  backing_store = {
    path   = libvirt_volume.node_base.path
    format = {
      type = libvirt_volume.node_base.target.format.type
    }
  }
}

# Cloud-init configuration
# requires count and a new instance for each machine as this is where the host gets it name ( among other bits ;-) )
resource "libvirt_cloudinit_disk" "cloud_init" {

  count = var.node_count
  name  = "${var.node_name}${count.index}-cloudinit"

  # User-data: Configure root password, enable SSH, install packages
  user_data = <<-EOF
    #cloud-configdsure cvan
    users:     
      # - default creates cloud-user?
      - name: ${var.user_name}
        groups: [${var.user_groups}]
        # places a specific rule in the sudoers.d dir so do not need to be in wheel, wheel prompts for passwd
        sudo: "${var.user_sudo}" 
        ssh_authorized_keys: 
          ${var.user_key}
    
    # Install and enable SSH server
    packages:
      - openssh-server

    # Set timezone
    timezone: "${var.node_tz}"

    # Final message on console
    final_message: "${var.node_name}${count.index} is ready! SSH: ssh root@<IP>"
  EOF

  # Meta-data: Instance identification
  meta_data = <<-EOF
    instance-id: "${var.node_name}${count.index}"
    local-hostname: "${var.node_name}${count.index}"
  EOF

  # Network config: Use DHCP (default behavior)
  network_config = <<-EOF
    version: 2
    ethernets:
      enp1s0:
        dhcp4: true
  EOF
}

# Upload cloud-init ISO for VM1 to a volume
resource "libvirt_volume" "cloudinit" {
  count = var.node_count
  name  = "${var.node_name}${count.index}-cloudinit.iso"
  pool  = var.base_image_pool
  # Format will be auto-detected as "iso"
  create = {
    content = {
      url = libvirt_cloudinit_disk.cloud_init[count.index].path
    }
  }
}

# Virtual Machine 1
resource "libvirt_domain" "virtual_machine" {
  count  = var.node_count
  name   = "${var.node_name}${count.index}"
  memory = var.node_memory
  vcpu   = var.node_vcpu_count
  type   = var.node_type

  features = { 
    acpi = true, 
    apic = {}
  }

  # Boot configuration
  os = {
    type         = "hvm"
    type_arch    = "x86_64"
    type_machine = "q35"
    firmware     = "efi"
  }

  cpu = {
    mode = var.node_cpu
  }

  # Attached disks
  devices = {

    disks = [
      # Main system disk
      {
        boot = { 
          order = 1 
        }
        source = {
          volume = {
            pool   = libvirt_volume.vol_disk[count.index].pool
            volume = libvirt_volume.vol_disk[count.index].name
          }
        }
        target = {
          bus = "virtio"
          dev = "vda"
        }
        driver = {
          type = "qcow2"
        }
      },
      # Cloud-init config disk (will be detected automatically)
      {
        device = "cdrom"
        source = {
          volume = {
            pool   = libvirt_volume.cloudinit[count.index].pool
            volume = libvirt_volume.cloudinit[count.index].name
          }
        }
        target = {
          bus = "sata"
          dev = "sda"
        }
      }
    ]

    # Network interface on default network (DHCP)
    interfaces = [
      {
        type  = "network"
        model = { 
          type = "virtio" 
        }
        source = {
          network = {
            network = "default"
          }
        }
      }
    ]

    # Graphics console (VNC)
    graphics = [
      {
        vnc = {
          auto_port = true
          listen    = "127.0.0.1"
        }
      }
    ]

    consoles = [
      {
        type   = "pty"
        target = { type = "serial", port = 0 }
      }
    ]

  }

  # Start the VM automatically
  running = var.node_start
  # set to start automatically
  autostart = var.node_autostart

}
