# ── IP addresses ─────────────────────────────────────────────────────
output "app_server_public_ip" {
  description = "Public IP of the app server"
  value       = module.compute.app_server_public_ip
}

output "jenkins_server_public_ip" {
  description = "Public IP of the Jenkins server"
  value       = module.compute.jenkins_server_public_ip
}

# ── Service URLs ─────────────────────────────────────────────────────
output "app_dashboard_url" {
  description = "Traffic Management Dashboard (Nginx → Flask)"
  value       = "http://${module.compute.app_server_public_ip}"
}

output "grafana_url" {
  description = "Grafana dashboard"
  value       = "http://${module.compute.app_server_public_ip}:3000"
}

output "prometheus_url" {
  description = "Prometheus UI"
  value       = "http://${module.compute.app_server_public_ip}:9090"
}

output "jenkins_url" {
  description = "Jenkins UI"
  value       = "http://${module.compute.jenkins_server_public_ip}:8080"
}

# ── SSH commands ─────────────────────────────────────────────────────
output "ssh_app_server" {
  description = "SSH command for the app server"
  value       = "ssh -i ${var.ssh_private_key_path} ubuntu@${module.compute.app_server_public_ip}"
}

output "ssh_jenkins_server" {
  description = "SSH command for the Jenkins server"
  value       = "ssh -i ${var.ssh_private_key_path} ubuntu@${module.compute.jenkins_server_public_ip}"
}
