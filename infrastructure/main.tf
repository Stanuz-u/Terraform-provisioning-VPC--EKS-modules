data "aws_availability_zones" "available" {
  state = "available"
}

module "vpc" {
  source = "./modules/vpc"

  name = "retail-store-vpc"
  cidr = "10.0.0.0/16"

  azs = slice(
    data.aws_availability_zones.available.names,
    0,
    2
  )
}

module "eks" {
  source = "./modules/eks"

  cluster_name    = "retail-store-cluster"
  cluster_version = "1.37"

  vpc_id          = module.vpc.vpc_id
  private_subnets = module.vpc.private_subnets

  admin_cidrs = var.admin_cidrs

  admin_principal_arn = var.admin_principal_arn
}