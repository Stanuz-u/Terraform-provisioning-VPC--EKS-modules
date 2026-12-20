resource "aws_iam_policy" "load_balancer_controller" {
  name        = "RetailStoreAWSLoadBalancerControllerPolicy"
  description = "Permissions for AWS Load Balancer Controller v3.6.3"

  policy = file(
    "${path.module}/policies/aws-load-balancer-controller-v3.6.3.json"
  )
}

resource "aws_iam_role" "load_balancer_controller" {
  name = "RetailStoreAWSLoadBalancerControllerRole"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Federated = module.eks.oidc_provider_arn
        }

        Action = "sts:AssumeRoleWithWebIdentity"

        Condition = {
          StringEquals = {
            "${module.eks.oidc_provider}:aud" = "sts.amazonaws.com"

            "${module.eks.oidc_provider}:sub" = "system:serviceaccount:kube-system:aws-load-balancer-controller"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "load_balancer_controller" {
  role       = aws_iam_role.load_balancer_controller.name
  policy_arn = aws_iam_policy.load_balancer_controller.arn
}

output "lbc_controller_role_arn" {
  value = aws_iam_role.load_balancer_controller.arn
}