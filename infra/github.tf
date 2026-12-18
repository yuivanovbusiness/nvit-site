# github.tf: 5. Let GitHub Actions in, without any stored keys (OIDC, CDOPS 103)

# AWS trusts login cards (tokens) signed by GitHub. One per AWS account.
resource "aws_iam_openid_connect_provider" "github" {
  count          = var.create_oidc_provider ? 1 : 0 # create it only if asked (1 copy or 0)
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"] # the cards are meant for AWS
}

# If CDOPS 103 already created it, read the existing one instead
data "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 0 : 1
  url   = "https://token.actions.githubusercontent.com"
}

# A local value: the provider's ARN, whichever of the two blocks above exists
locals {
  oidc_provider_arn = (
    var.create_oidc_provider
    ? aws_iam_openid_connect_provider.github[0].arn
    : data.aws_iam_openid_connect_provider.github[0].arn
  )
}

# The role the pipeline takes on: only jobs in YOUR repository,
# in its "prod" environment
resource "aws_iam_role" "deploy" {
  name = "${var.project}-github-deploy"

  # The trust policy: WHO may take on this role
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = local.oidc_provider_arn } # someone with a GitHub card...
      Action    = "sts:AssumeRoleWithWebIdentity"         # ...swapping it for AWS keys
      Condition = {
        # The card must be meant for AWS
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
        }
        # The card must come from this repository's prod environment
        StringLike = {
          "token.actions.githubusercontent.com:sub" = [
            # classic format: repo:OWNER/REPO:environment:NAME
            "repo:${var.github_owner}/${var.github_repo}:environment:prod",
            # format for repositories created after 15 July 2026
            "repo:${var.github_owner}@*/${var.github_repo}@*:environment:prod",
          ]
        }
      }
    }]
  })
}

# What the pipeline may DO: push to THIS registry, and run commands on THIS server
resource "aws_iam_role_policy" "deploy" {
  name = "push-and-deploy"
  role = aws_iam_role.deploy.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "LogInToEcr" # a name for this statement
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*" # this action has no narrower resource
      },
      {
        Sid    = "PushImages"
        Effect = "Allow"
        Action = [ # the steps of a docker push
          "ecr:BatchCheckLayerAvailability",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage",
          "ecr:BatchGetImage",
          "ecr:DescribeImages",
        ]
        Resource = aws_ecr_repository.app.arn # only our repository
      },
      {
        Sid    = "RunTheDeployScript"
        Effect = "Allow"
        Action = "ssm:SendCommand"
        Resource = [
          aws_instance.web.arn,                                     # only our server...
          "arn:aws:ssm:${var.region}::document/AWS-RunShellScript", # ...only shell commands
        ]
      },
      {
        Sid      = "ReadTheResult"
        Effect   = "Allow"
        Action   = "ssm:GetCommandInvocation" # read what the command printed
        Resource = "*"
      },
    ]
  })
}
