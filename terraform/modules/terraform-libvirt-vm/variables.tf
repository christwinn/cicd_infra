variable "base_image" {
  type = string
}
variable "base_image_pool" {
  default = "default"
}
variable "base_image_type" {
  default = "qcow2"
}

variable "node_name" {
  type = string
  default = "node"
}
variable "node_domain" {
  type = string
  default = ""
}
variable "node_count" {
  type = number
  default = 1
}
variable "node_start" {
  type = bool
  default = true
}
variable "node_autostart" {
  type = bool
  default = true
}

variable "node_vol_disk_size" {
  # RHEL would like 20GiB we went 10GiB
  #default = 5368709120 # 5GiB # crash and burn, minimum stated is 10 but we tried
  default = 10737418240 # 10GiB
  #default = 21474836480 # 20GiB
}
variable "node_memory" {
  default = 1048576 #2097152 # 2 GB in KiB (1024 * 1024)
}
variable "node_type" {
  default = "kvm"
}
variable "node_vcpu_count" {
  default = 1
}
variable "node_cpu" {
  default = "host-passthrough"
}

variable "timezone" {
  default = "UTC"
}

variable "user_name" {
  default = "student"
}
variable "user_groups" {
  default = "wheel"
}
variable "user_sudo" {
  default = "ALL=(ALL) NOPASSWD: ALL"
}
variable "user_key" {
  default = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEbokJlaIr/WnqPof0h1ydOLGxCKEUea4zDhYETIaFW5"
}