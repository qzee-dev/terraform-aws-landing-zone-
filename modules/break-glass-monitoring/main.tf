data "aws_caller_identity" "current" {}

resource "aws_sns_topic" "alerts" {
  name              = var.topic_name
  kms_master_key_id = aws_kms_key.alerts.id
}

resource "aws_kms_key" "alerts" {
  description             = "Break-glass alert SNS KMS key"
  enable_key_rotation     = true
  deletion_window_in_days = 30
}

resource "aws_cloudwatch_event_rule" "root_sign_in" {
  name        = "${var.topic_name}-root-sign-in"
  description = "Alerts on root console sign-in activity in this account."

  event_pattern = jsonencode({
    source        = ["aws.signin"]
    "detail-type" = ["AWS Console Sign In via CloudTrail"]
    detail = {
      userIdentity = {
        type = ["Root"]
      }
    }
  })
}

resource "aws_cloudwatch_event_rule" "sensitive_iam_changes" {
  name        = "${var.topic_name}-sensitive-iam-changes"
  description = "Alerts on sensitive IAM identity and policy changes in this account."

  event_pattern = jsonencode({
    source        = ["aws.iam"]
    "detail-type" = ["AWS API Call via CloudTrail"]
    detail = {
      eventName = [
        "CreateAccessKey",
        "UpdateAccessKey",
        "DeleteAccessKey",
        "CreateLoginProfile",
        "UpdateLoginProfile",
        "DeleteLoginProfile",
        "CreatePolicy",
        "DeletePolicy",
        "CreatePolicyVersion",
        "SetDefaultPolicyVersion",
        "CreateRole",
        "DeleteRole",
        "AttachRolePolicy",
        "DetachRolePolicy",
        "PutRolePolicy",
        "DeleteRolePolicy",
        "UpdateAssumeRolePolicy",
        "CreateUser",
        "DeleteUser",
        "CreateSAMLProvider",
        "DeleteSAMLProvider"
      ]
    }
  })
}

resource "aws_cloudwatch_event_rule" "organization_policy_changes" {
  name        = "${var.topic_name}-org-policy-changes"
  description = "Alerts on AWS Organizations policy changes in this account."

  event_pattern = jsonencode({
    source        = ["aws.organizations"]
    "detail-type" = ["AWS API Call via CloudTrail"]
    detail = {
      eventName = [
        "AttachPolicy",
        "DetachPolicy",
        "CreatePolicy",
        "UpdatePolicy",
        "DeletePolicy"
      ]
    }
  })
}

resource "aws_cloudwatch_event_rule" "emergency_role_use" {
  count       = length(var.emergency_role_arns) == 0 ? 0 : 1
  name        = "${var.topic_name}-emergency-role-use"
  description = "Alerts when a configured emergency IAM role is assumed."

  event_pattern = jsonencode({
    source        = ["aws.sts"]
    "detail-type" = ["AWS API Call via CloudTrail"]
    detail = {
      eventName = ["AssumeRole"]
      requestParameters = {
        roleArn = var.emergency_role_arns
      }
    }
  })
}

resource "aws_sns_topic_policy" "events" {
  arn = aws_sns_topic.alerts.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AllowAccountEventBridgeRules"
      Effect    = "Allow"
      Principal = { Service = "events.amazonaws.com" }
      Action    = "sns:Publish"
      Resource  = aws_sns_topic.alerts.arn
      Condition = {
        StringEquals = {
          "aws:SourceAccount" = data.aws_caller_identity.current.account_id
        }
        ArnEquals = {
          "aws:SourceArn" = concat(
            [
              aws_cloudwatch_event_rule.root_sign_in.arn,
              aws_cloudwatch_event_rule.sensitive_iam_changes.arn,
              aws_cloudwatch_event_rule.organization_policy_changes.arn
            ],
            aws_cloudwatch_event_rule.emergency_role_use[*].arn
          )
        }
      }
    }]
  })
}

resource "aws_cloudwatch_event_target" "root_sign_in" {
  rule      = aws_cloudwatch_event_rule.root_sign_in.name
  target_id = "break-glass-alerts"
  arn       = aws_sns_topic.alerts.arn

  depends_on = [aws_sns_topic_policy.events]
}

resource "aws_cloudwatch_event_target" "sensitive_iam_changes" {
  rule      = aws_cloudwatch_event_rule.sensitive_iam_changes.name
  target_id = "break-glass-alerts"
  arn       = aws_sns_topic.alerts.arn

  depends_on = [aws_sns_topic_policy.events]
}

resource "aws_cloudwatch_event_target" "organization_policy_changes" {
  rule      = aws_cloudwatch_event_rule.organization_policy_changes.name
  target_id = "break-glass-alerts"
  arn       = aws_sns_topic.alerts.arn

  depends_on = [aws_sns_topic_policy.events]
}

resource "aws_cloudwatch_event_target" "emergency_role_use" {
  count     = length(var.emergency_role_arns) == 0 ? 0 : 1
  rule      = aws_cloudwatch_event_rule.emergency_role_use[0].name
  target_id = "break-glass-alerts"
  arn       = aws_sns_topic.alerts.arn

  depends_on = [aws_sns_topic_policy.events]
}

resource "aws_sns_topic_subscription" "email" {
  for_each  = toset(var.alert_emails)
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = each.value
}
