# ------------------------------------------------------------------
# GitHub Actions -> ECR, with NO stored keys (OPTIONAL, off by default).
# GitHub proves who it is with a short-lived signed token (OIDC).
# AWS trusts that token ONLY for this repo's main branch, and the role
# can ONLY push images to our 8 ECR repos. It costs $0.
# Turn on:  enable_github_actions = true   (see docs/aws-access.md)
# ------------------------------------------------------------------

locals {
  gha = var.enable_github_actions
  gha_provider_arn = (
    !local.gha ? "" :
    var.create_github_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : var.github_oidc_provider_arn
  )
}

# The "phone number" AWS uses to check GitHub's tokens. One per account.
resource "aws_iam_openid_connect_provider" "github" {
  count          = local.gha && var.create_github_oidc_provider ? 1 : 0
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

data "aws_iam_policy_document" "gha_trust" {
  count = local.gha ? 1 : 0

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [local.gha_provider_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
    # Only THIS repo, only its main branch. Any other repo is refused.
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${var.github_repo}:ref:refs/heads/main"]
    }
  }
}

resource "aws_iam_role" "gha_ecr" {
  count              = local.gha ? 1 : 0
  name               = "${var.name}-gha-ecr"
  assume_role_policy = data.aws_iam_policy_document.gha_trust[0].json
}

data "aws_iam_policy_document" "gha_ecr" {
  count = local.gha ? 1 : 0

  statement { # the login token is not tied to one repo
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }
  statement { # push (and pull) only the 8 lab repos
    actions = [
      "ecr:BatchCheckLayerAvailability", "ecr:InitiateLayerUpload", "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload", "ecr:PutImage", "ecr:BatchGetImage", "ecr:GetDownloadUrlForLayer",
    ]
    resources = [for r in aws_ecr_repository.svc : r.arn]
  }
}

resource "aws_iam_role_policy" "gha_ecr" {
  count  = local.gha ? 1 : 0
  name   = "push-images"
  role   = aws_iam_role.gha_ecr[0].id
  policy = data.aws_iam_policy_document.gha_ecr[0].json
}
