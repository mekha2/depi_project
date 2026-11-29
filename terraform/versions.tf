terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }

  # ── Remote backend (uncomment when ready) ──────────────────────────
  # backend "s3" {
  #   bucket  = "YOUR-TFSTATE-BUCKET"
  #   key     = "traffic-dashboard/terraform.tfstate"
  #   region  = "eu-north-1"
  #   encrypt = true
  # }
}
