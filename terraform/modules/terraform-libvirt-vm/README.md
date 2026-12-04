# terraform-libvirt-vm

Experimented on a Dell Latitude E7440 and the upstream example to fire up a couple of VM's worked for Ubuntu and alpine but RedHat was a failure. 
Tinkered with the VM settings in resource.libvirt_domain.vritual_machine to get Red Hat to fire up. 

Moved to generated terraform code to this module to simply create ${node_count} copies based on the ${base_image} as below.

``` tf
module "terraform-libvirt-rhel" {
    
    source     = "./modules/terraform-libvirt-vm"
    node_name  = "node"
    node_count = 3
    base_image = "file:///media/iso/rhel10.qcow2"

}
```

creates node0, node1, node2 based on the RedHat 10 image at /media/iso/rhel10.qcow2


``` tf
module "terraform-libvirt-ubuntu" {

  source     = "./modules/terraform-libvirt-vm"
  node_name  = "ubuntu"
  node_count = 3
  base_image = "https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-amd64.img"
  
  node_vol_disk_size = 5368709120

}
```

creates ubuntu0, ubuntu1, ubunut2 based on the Ubuntu image at 
[https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-amd64.img](https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-amd64.img)

## hostname
hostname in generated on apply as we require the index for the unique hostname.

if node_domain is set then $node_name$index.$node_domain 
if node_domain is not specified then it is just $node_name$index
