data "aws_ssoadmin_instances" "this" {}

locals {
  instance_arn = one(data.aws_ssoadmin_instances.this.arns)

  managed_policy_attachments = {
    for pair in flatten([
      for permission_set_name, permission_set in var.permission_sets : [
        for policy_arn in permission_set.managed_policy_arns : {
          key                 = "${permission_set_name}-${policy_arn}"
          permission_set_name = permission_set_name
          policy_arn          = policy_arn
        }
      ]
    ]) : pair.key => pair
  }

  account_assignments = {
    for pair in flatten([
      for assignment_name, assignment in var.assignments : [
        for account_id in assignment.target_account_ids : {
          key                 = "${assignment_name}-${account_id}"
          permission_set_name = assignment.permission_set_name
          principal_id        = assignment.principal_id
          account_id          = account_id
        }
      ]
    ]) : pair.key => pair
  }
}

resource "aws_ssoadmin_permission_set" "this" {
  for_each = var.permission_sets

  name             = each.key
  description      = each.value.description
  instance_arn     = local.instance_arn
  session_duration = each.value.session_duration
}

resource "aws_ssoadmin_permission_set_inline_policy" "this" {
  for_each = {
    for name, permission_set in var.permission_sets :
    name => permission_set if permission_set.inline_policy_json != ""
  }

  inline_policy      = each.value.inline_policy_json
  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.key].arn
}

resource "aws_ssoadmin_managed_policy_attachment" "this" {
  for_each = local.managed_policy_attachments

  instance_arn       = local.instance_arn
  managed_policy_arn = each.value.policy_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.permission_set_name].arn
}

resource "aws_ssoadmin_account_assignment" "this" {
  for_each = local.account_assignments

  instance_arn       = local.instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this[each.value.permission_set_name].arn
  principal_id       = each.value.principal_id
  principal_type     = "GROUP"
  target_id          = each.value.account_id
  target_type        = "AWS_ACCOUNT"
}
