locals {
  cred_name       = ("" != var.prefix) ? format("%s-%s", var.prefix, var.name) : var.name
  create_creds    = ("" == var.aws_cloud_credentials_name)
  create_iam_user = local.create_creds && var.aws_create_iam_user
  aws_access_key  = local.create_iam_user ? aws_iam_access_key.this[0].id : try(coalesce(var.xc_aws_access_key, var.aws_access_key), null)
  aws_secret_key  = local.create_iam_user ? aws_iam_access_key.this[0].secret : try(coalesce(var.xc_aws_secret_key, var.aws_secret_key), null)
}

resource "aws_iam_user" "this" {
  count = local.create_iam_user ? 1 : 0
  name  = local.cred_name
}

resource "aws_iam_user_policy_attachment" "this" {
  count      = local.create_iam_user ? 1 : 0
  user       = aws_iam_user.this[0].name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_iam_access_key" "this" {
  count = local.create_iam_user ? 1 : 0
  user  = aws_iam_user.this[0].name
}

resource "time_sleep" "wait_for_iam" {
  count           = local.create_iam_user ? 1 : 0
  create_duration = "15s"

  depends_on = [
    aws_iam_user_policy_attachment.this,
    aws_iam_access_key.this,
  ]
}

resource "f5xc_cloud_credentials" "this" {
  count     = local.create_creds ? 1 : 0
  name      = local.cred_name
  namespace = "system"

  cloud_choice = {
    aws_secret_key = {
      access_key = local.aws_access_key
      secret_key = {
        secret_info_choice = {
          clear_secret_info = {
            url = format("string:///%s", base64encode(local.aws_secret_key))
          }
        }
      }
    }
  }

  depends_on = [time_sleep.wait_for_iam]
}
