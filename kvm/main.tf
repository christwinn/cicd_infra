# ref: https://github.com/dmacvicar/terraform-provider-libvirt/blob/main/examples/two_vms_with_cloudinit.tf
# tinkering was required
resource "libvirt_volume" "rhel10_base" {
  name   = "rhel10.qcow2"
  pool   = "default"
  target = {
    format = {
      type = "qcow2"
    }
  }

  create = {
    content = {
      url = "file:///media/iso/rhel10.qcow2"
    }
  }
}

# Create boot disk for VM1 (uses base image as backing store)
resource "libvirt_volume" "vm1_disk" {
  name   = "vm1-disk.qcow2"
  pool   = "default"
  target = {
    format = {
      type = "qcow2"
    }
  }

  # Start with 2GB, will grow as needed
  # RH requires 20
  capacity = 21474836480 # 2GB in bytes

  backing_store = {
    path   = libvirt_volume.rhel10_base.path
    format = {
      type = "qcow2"
    }
  }
}

# Cloud-init configuration for VM1
resource "libvirt_cloudinit_disk" "vm1_init" {
  name = "vm1-cloudinit"

  # User-data: Configure root password, enable SSH, install packages
  user_data = <<-EOF
    #cloud-configdsure cvan
    users:     
      - default
      - name: student
        groups: [wheel]
        sudo: "ALL=(ALL) NOPASSWD: ALL"
        ssh_authorized_keys: 
          ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEbokJlaIr/WnqPof0h1ydOLGxCKEUea4zDhYETIaFW5
    
    # Install and enable SSH server
    packages:
      - openssh-server

    # Set timezone
    timezone: UTC

    # Final message on console
    final_message: "VM1 is ready! SSH: ssh root@<IP>"
  EOF

  # Meta-data: Instance identification
  meta_data = <<-EOF
    instance-id: vm1-001
    local-hostname: rhel-vm1
  EOF

  # Network config: Use DHCP (default behavior)
  network_config = <<-EOF
    version: 2
    ethernets:
      eth0:
        dhcp4: true
  EOF
}

# Upload cloud-init ISO for VM1 to a volume
resource "libvirt_volume" "vm1_cloudinit" {
  name = "vm1-cloudinit.iso"
  pool = "default"
  # Format will be auto-detected as "iso"

  create = {
    content = {
      url = libvirt_cloudinit_disk.vm1_init.path
    }
  }
}

# Virtual Machine 1
resource "libvirt_domain" "vm1" {
  name   = "rhel-vm1"
  memory = 2097152 # 2 GB in KiB (1024 * 1024)
  vcpu   = 1
  type   = "kvm"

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
    mode = "host-passthrough"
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
            pool   = libvirt_volume.vm1_disk.pool
            volume = libvirt_volume.vm1_disk.name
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
            pool   = libvirt_volume.vm1_cloudinit.pool
            volume = libvirt_volume.vm1_cloudinit.name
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
        model = { type = "virtio" }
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
  running = true
}

# Outputs to help locate the VMs
output "vm1_id" {
  value       = libvirt_domain.vm1.id
  description = "Domain ID for VM1"
}

output "instructions" {
  value = <<-EOF

    Virtual machines have been created!

    To find IP addresses assigned by DHCP:
      sudo virsh domifaddr ubuntu-vm1
      sudo virsh domifaddr ubuntu-vm2

    Or check the DHCP leases:
      sudo virsh net-dhcp-leases default

    To connect via SSH (once you know the IP):
      ssh root@<IP-ADDRESS>
      Password: password

    To view VM console:
      sudo virsh console ubuntu-vm1
      sudo virsh console ubuntu-vm2

    To connect via VNC:
      1. Find VNC port: sudo virsh domdisplay ubuntu-vm1
      2. Connect with VNC client to that address

    Note: It may take 30-60 seconds after boot for cloud-init to complete
          and the SSH server to be available.
  EOF
}