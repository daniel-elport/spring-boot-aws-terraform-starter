# Policies are rendered by the real provider, which needs no account for that. Nothing is created.

provider "aws" {
  region                      = "eu-central-1"
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
}

override_data {
  target = data.aws_caller_identity.current
  values = { account_id = "123456789012" }
}

variables {
  github = { owner = "octo", owner_id = "123", repository = "service", repository_id = "456" }
}

run "only_main_of_this_repository_can_deploy" {
  command = plan

  assert {
    condition = join(",", flatten([
      for condition in data.aws_iam_policy_document.github.statement[0].condition : tolist(condition.values)
      if condition.variable == "token.actions.githubusercontent.com:sub"
    ])) == "repo:octo@123/service@456:ref:refs/heads/main"
    error_message = "The trust policy must name one branch of one repository."
  }
}

run "roles_are_only_created_inside_the_boundary" {
  command = plan

  assert {
    condition = alltrue([
      for statement in data.aws_iam_policy_document.deploy.statement :
      contains([for condition in statement.condition : condition.variable], "iam:PermissionsBoundary")
      if contains(statement.actions, "iam:CreateRole")
    ])
    error_message = "Creating a role must require the permissions boundary."
  }

  assert {
    condition = !contains(
      flatten([for statement in data.aws_iam_policy_document.deploy.statement : tolist(statement.actions)]),
      "iam:DeleteRolePermissionsBoundary"
    )
    error_message = "The pipeline must not be able to remove a boundary."
  }
}
