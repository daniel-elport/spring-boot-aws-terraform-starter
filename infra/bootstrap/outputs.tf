output "github_variables" {
  description = "Set these as Actions variables in the repository."
  value = {
    AWS_REGION               = var.region
    AWS_DEPLOY_ROLE          = aws_iam_role.deploy.arn
    ECR_REPOSITORY_URL       = aws_ecr_repository.this.repository_url
    TF_STATE_BUCKET          = aws_s3_bucket.state.bucket
    PERMISSIONS_BOUNDARY_ARN = aws_iam_policy.boundary.arn
  }
}
