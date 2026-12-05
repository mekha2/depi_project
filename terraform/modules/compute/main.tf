# ── App Server (Flask + k3s + Prometheus + Grafana) ─────────────────
resource "aws_instance" "app_server" {
  ami                         = var.ami_id
  instance_type               = var.app_instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [var.app_sg_id]
  key_name                    = var.key_name
  associate_public_ip_address = true
  monitoring                  = false # detailed monitoring disabled

  metadata_options {
    http_tokens   = "required" # IMDSv2
    http_endpoint = "enabled"
  }

  root_block_device {
    volume_size = 30
    volume_type = "gp3"
    encrypted   = true
  }

  tags = { Name = "${var.project_name}-app" }
}

# ── Jenkins Server ──────────────────────────────────────────────────
resource "aws_instance" "jenkins_server" {
  ami                         = var.ami_id
  instance_type               = var.jenkins_instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [var.jenkins_sg_id]
  key_name                    = var.key_name
  associate_public_ip_address = true
  monitoring                  = false # detailed monitoring disabled

  metadata_options {
    http_tokens   = "required" # IMDSv2
    http_endpoint = "enabled"
  }

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
    encrypted   = true
  }

  tags = { Name = "${var.project_name}-jenkins" }
}
