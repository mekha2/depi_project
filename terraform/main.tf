module "network" {
  source = "./modules/network"

  project_name       = var.project_name
  vpc_cidr           = var.vpc_cidr
  public_subnet_cidr = var.public_subnet_cidr
  availability_zone  = data.aws_availability_zones.available.names[0]
}

module "security" {
  source = "./modules/security"

  project_name = var.project_name
  vpc_id       = module.network.vpc_id
  admin_cidr   = var.admin_cidr
}

module "compute" {
  source = "./modules/compute"

  project_name          = var.project_name
  ami_id                = data.aws_ami.ubuntu.id
  app_instance_type     = var.app_instance_type
  jenkins_instance_type = var.jenkins_instance_type
  subnet_id             = module.network.public_subnet_id
  app_sg_id             = module.security.app_sg_id
  jenkins_sg_id         = module.security.jenkins_sg_id
  key_name              = data.aws_key_pair.deployer.key_name
}
