# ── Region & Project ─────────────────────────────────────────────────
variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "eu-north-1"
}

variable "project_name" {
  description = "Project name used for tagging"
  type        = string
  default     = "traffic-dashboard"
}

# ── Networking ───────────────────────────────────────────────────────
variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

# ── Access control ───────────────────────────────────────────────────
variable "admin_cidr" {
  description = "Your public IP in CIDR notation (e.g. 1.2.3.4/32). Used to restrict SSH and management ports. Must NOT be 0.0.0.0/0."
  type        = string

  validation {
    condition     = var.admin_cidr != "0.0.0.0/0"
    error_message = "admin_cidr must not be 0.0.0.0/0 — provide your own public IP with a /32 mask."
  }

  validation {
    condition     = can(cidrhost(var.admin_cidr, 0))
    error_message = "admin_cidr must be a valid CIDR block (e.g. 1.2.3.4/32)."
  }
}

variable "key_name" {
  description = "Name of an existing AWS EC2 key pair"
  type        = string
  default     = "traffic-key"
}

variable "ssh_private_key_path" {
  description = "Path to the SSH private key inside WSL (written into the Ansible inventory only, never read by Terraform)"
  type        = string
  default     = "/home/CHANGE_ME/.ssh/traffic-key.pem"
}

# ── Instance types ───────────────────────────────────────────────────
variable "app_instance_type" {
  description = "EC2 instance type for the app / k3s server"
  type        = string
  default     = "t3.medium"
}

variable "jenkins_instance_type" {
  description = "EC2 instance type for the Jenkins server"
  type        = string
  default     = "t3.small"
}
