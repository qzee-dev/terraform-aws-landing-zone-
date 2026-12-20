
# 1. Configure SSO
aws configure sso

# 2. Authenticate
aws sso login --profile management-bootstrap

# 3. Set the SSO profile
export AWS_PROFILE="management-bootstrap"

# 4. Set region
export AWS_REGION="eu-west-1"
export AWS_DEFAULT_REGION="eu-west-1"

# 5. Verify management account
aws sts get-caller-identity \
  --query '{Account:Account,Arn:Arn}' \
  --output table

# 6. Identify generic management role
aws iam list-roles \
  --query 'Roles[].RoleName' \
  --output table

# 7. Get generic management role ARN
aws iam get-role \
  --role-name "ManagementBootstrapRole" \
  --query 'Role.Arn' \
  --output text

# 8. Configure assumed-role profile
aws configure set role_arn \
  "arn:aws:iam::123456789012:role/ManagementBootstrapRole" \
  --profile management-bootstrap-assumed

aws configure set source_profile \
  "management-bootstrap" \
  --profile management-bootstrap-assumed

aws configure set region eu-west-1 \
  --profile management-bootstrap-assumed

# 9. Select assumed-role profile
export AWS_PROFILE="management-bootstrap-assumed"

# 10. Verify assumed identity
aws sts get-caller-identity

# 11. Create Terraform bootstrap variables
cp bootstrap/terraform.tfvars.example bootstrap/terraform.tfvars