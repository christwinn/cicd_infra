module "terraform-libvirt-rh" {

    source = "./modules/terraform-libvirt-vm"

    node_name   = "node"
    node_count  = 5
    node_domain = "rhel.example.com"
    base_image  = "file:///media/iso/rhel10.qcow2"

}

module "terraform-libvirt-ubuntu" {

    source = "./modules/terraform-libvirt-vm"
    # wierdly 1st time I ran this the ubuntu failed to get ip!
    # destroy and apply fixed with no changes! 
    node_name  = "ubuntu"
    node_count = 3
    base_image = "https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-amd64.img"
    node_vol_disk_size = 5368709120

}