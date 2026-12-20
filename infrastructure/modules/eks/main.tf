module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "21.30.2"

  name               = var.cluster_name
  kubernetes_version = var.cluster_version

  vpc_id     = var.vpc_id
  subnet_ids = var.private_subnets

  enable_irsa = true

  endpoint_private_access      = true
  endpoint_public_access       = true
  endpoint_public_access_cidrs = var.admin_cidrs

  enable_cluster_creator_admin_permissions = true

  addons = {
    vpc-cni = {
      most_recent    = true
      before_compute = true
    }

    coredns = {
      most_recent = true
    }

    kube-proxy = {
      most_recent = true
    }
  }

  eks_managed_node_groups = {
    retail_workers = {
      name = "retail-workers"

      instance_types = ["m7i-flex.large"]

      min_size     = 2
      desired_size = 2
      max_size     = 3

      subnet_ids = var.private_subnets

      capacity_type = "ON_DEMAND"
    }
  }

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
    Project     = "retail-store"
  }
}
