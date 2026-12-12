variable "permission_sets" {
  description = "Named Identity Center permission sets with reviewed inline and/or AWS-managed policies."
  type = map(object({
    description         = string
    session_duration    = string
    managed_policy_arns = set(string)
    inline_policy_json  = string
  }))
  default = {}

  validation {
    condition = alltrue([
      for permission_set in values(var.permission_sets) :
      length(permission_set.managed_policy_arns) > 0 ||
      permission_set.inline_policy_json != ""
    ])
    error_message = "Every permission set must have at least one managed policy or an inline policy."
  }

  validation {
    condition = alltrue([
      for permission_set in values(var.permission_sets) :
      permission_set.inline_policy_json == "" || can(jsondecode(permission_set.inline_policy_json))
    ])
    error_message = "Each non-empty inline_policy_json must be valid JSON."
  }

  validation {
    condition = alltrue(flatten([
      for permission_set in values(var.permission_sets) : [
        for policy_arn in permission_set.managed_policy_arns :
        can(regex("^arn:aws:iam::(aws|[0-9]{12}):policy/.+$", policy_arn))
      ]
    ]))
    error_message = "Managed policy references must be AWS or customer-managed IAM policy ARNs."
  }

  validation {
    condition = alltrue([
      for permission_set in values(var.permission_sets) :
      can(regex("^PT([1-9]|1[0-2])H$", permission_set.session_duration))
    ])
    error_message = "Permission-set session durations must use PT1H through PT12H."
  }
}

variable "assignments" {
  description = "Group-to-permission-set assignments. Each assignment can target multiple explicit account IDs."
  type = map(object({
    permission_set_name = string
    principal_id        = string
    target_account_ids  = set(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for assignment in values(var.assignments) :
      contains(keys(var.permission_sets), assignment.permission_set_name) &&
      length(assignment.principal_id) > 0 &&
      !strcontains(assignment.principal_id, "<") &&
      length(assignment.target_account_ids) > 0 &&
      alltrue([
        for account_id in assignment.target_account_ids :
        can(regex("^[0-9]{12}$", account_id))
      ])
    ])
    error_message = "Assignments must reference a configured permission set, a real group ID, and one or more 12-digit account IDs."
  }

  validation {
    condition = length(distinct(flatten([
      for assignment in values(var.assignments) : [
        for account_id in assignment.target_account_ids :
        "${assignment.permission_set_name}:${assignment.principal_id}:${account_id}"
      ]
      ]))) == length(flatten([
      for assignment in values(var.assignments) : [
        for account_id in assignment.target_account_ids :
        "${assignment.permission_set_name}:${assignment.principal_id}:${account_id}"
      ]
    ]))
    error_message = "An Identity Center group, permission set, and account can have only one assignment."
  }
}
