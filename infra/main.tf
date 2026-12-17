module "network" {
  source = "./modules/network"

  name = var.name
}

module "database" {
  source = "./modules/database"

  name                     = var.name
  vpc_id                   = module.network.vpc_id
  subnet_ids               = module.network.private_subnet_ids
  client_security_group_id = module.service.security_group_id
  protect_data             = var.protect_data
}

module "service" {
  source = "./modules/service"

  name                     = var.name
  region                   = var.region
  image                    = var.image
  vpc_id                   = module.network.vpc_id
  subnet_ids               = module.network.public_subnet_ids
  domain                   = var.domain
  permissions_boundary_arn = var.permissions_boundary_arn

  database = {
    host       = module.database.host
    name       = module.database.name
    secret_arn = module.database.secret_arn
  }
}
