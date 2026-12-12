resource "aws_iam_role" "pipeline" {
  name        = var.role_name
  description = "GitHub Actions role limited to approved landing-zone deployment roles."

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "ExactGitHubActionsSubjects"
      Effect = "Allow"
      Principal = {
        Federated = var.oidc_provider_arn
      }
      Action = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = var.allowed_subjects
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "assume_deployment_roles" {
  count = length(var.target_deployment_role_arns) == 0 ? 0 : 1

  name = "${var.role_name}-assume-approved-deployment-roles"
  role = aws_iam_role.pipeline.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "AssumeOnlyApprovedDeploymentRoles"
      Effect   = "Allow"
      Action   = "sts:AssumeRole"
      Resource = var.target_deployment_role_arns
    }]
  })
}
