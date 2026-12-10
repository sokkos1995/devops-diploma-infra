locals {
  # Public half only. Committed so CI can apply the node group without a home directory.
  ssh_public_key = trimspace(file("${path.module}/ssh-public-key.pub"))
}
