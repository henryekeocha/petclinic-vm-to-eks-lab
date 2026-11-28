# A private bucket for the legacy VMs' jars and config bundle.

resource "aws_s3_bucket" "artifacts" {
  bucket        = "${var.name}-lab-artifacts-${data.aws_caller_identity.current.account_id}"
  force_destroy = true # teardown empties it first
}

resource "aws_s3_bucket_public_access_block" "artifacts" {
  bucket                  = aws_s3_bucket.artifacts.id
  block_public_acls       = true # nothing in here is ever public
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
