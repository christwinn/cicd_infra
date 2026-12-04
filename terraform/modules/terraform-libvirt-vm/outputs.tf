# Outputs to help locate the VMs
output "virtual_machine_id" {
  value       = libvirt_domain.virtual_machine[*].id
  description = "Domain ID for VM1"
}

# Outputs to help locate the VMs
output "virtual_machine_running" {
  value       = libvirt_domain.virtual_machine[*].running
  description = "is running?"
}

output "instructions" {
  
  value = <<-EOF
    - replace * with machine (zero based) indexes
    Virtual machines ${var.node_name}* have been created!

    To find IP addresses assigned by DHCP:
      sudo virsh domifaddr ${var.node_name}*

    sudo virsh net-dhcp-leases default
    sudo virsh console ${var.node_name}*
  EOF

}