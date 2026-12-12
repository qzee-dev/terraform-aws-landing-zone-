resource "aws_iam_role" "deployment" {
  name                 = var.role_name
  description          = var.description
  max_session_duration = var.max_session_duration

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "TrustExactPipelineRole"
      Effect = "Allow"
      Principal = {
        AWS = var.trusted_pipeline_role_arn
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "deployment" {
  name   = "${var.role_name}-permissions"
  role   = aws_iam_role.deployment.id
  policy = var.permissions_policy_json
}
