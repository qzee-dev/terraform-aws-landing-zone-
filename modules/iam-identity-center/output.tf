output "permission_set_arns" {
  description = "Permission-set ARNs keyed by configured permission-set name."
  value = {
    for name, permission_set in aws_ssoadmin_permission_set.this :
    name => permission_set.arn
  }
}
