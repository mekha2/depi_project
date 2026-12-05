resource "local_file" "ansible_inventory" {
  filename        = "${path.module}/../ansible/inventory/aws.yml"
  file_permission = "0644"

  content = templatefile("${path.module}/inventory.tftpl", {
    app_server_ip        = module.compute.app_server_public_ip
    jenkins_server_ip    = module.compute.jenkins_server_public_ip
    ssh_private_key_path = var.ssh_private_key_path
  })
}
