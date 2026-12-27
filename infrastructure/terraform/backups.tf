data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "node_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_s3_bucket" "etcd_snapshots" {
  bucket = "ventures-k3s-etcd-${data.aws_caller_identity.current.account_id}-${var.aws_region}"
  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_public_access_block" "etcd_snapshots" {
  bucket                  = aws_s3_bucket.etcd_snapshots.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "etcd_snapshots" {
  bucket = aws_s3_bucket.etcd_snapshots.id
  versioning_configuration { status = "Enabled" }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "etcd_snapshots" {
  bucket = aws_s3_bucket.etcd_snapshots.id
  rule {
    apply_server_side_encryption_by_default { sse_algorithm = "AES256" }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "etcd_snapshots" {
  bucket     = aws_s3_bucket.etcd_snapshots.id
  depends_on = [aws_s3_bucket_versioning.etcd_snapshots]
  rule {
    id     = "expire-old-snapshots"
    status = "Enabled"
    filter { prefix = "etcd/" }
    expiration { days = 30 }
    noncurrent_version_expiration { noncurrent_days = 30 }
  }
}

data "aws_iam_policy_document" "snapshot_access" {
  statement {
    actions   = ["s3:ListBucket", "s3:GetBucketLocation"]
    resources = [aws_s3_bucket.etcd_snapshots.arn]
  }
  statement {
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.etcd_snapshots.arn}/etcd/*"]
  }
}

resource "aws_iam_role" "nodes" {
  name               = "ventures-k3s-snapshot-nodes"
  assume_role_policy = data.aws_iam_policy_document.node_assume_role.json
}
resource "aws_iam_role_policy" "snapshots" {
  name   = "etcd-snapshots"
  role   = aws_iam_role.nodes.id
  policy = data.aws_iam_policy_document.snapshot_access.json
}
resource "aws_iam_instance_profile" "nodes" {
  name = "ventures-k3s-snapshot-nodes"
  role = aws_iam_role.nodes.name
}
output "etcd_snapshot_bucket" {
  value       = aws_s3_bucket.etcd_snapshots.bucket
  description = "Private, versioned bucket for K3s etcd snapshots."
}
