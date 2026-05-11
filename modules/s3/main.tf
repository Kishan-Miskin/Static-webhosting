# ─────────────────────────────────────────────
# S3 Bucket for Static Website Hosting
# ─────────────────────────────────────────────

resource "aws_s3_bucket" "website" {
  bucket = var.bucket_name

  # Prevent accidental deletion of the bucket
  lifecycle {
    prevent_destroy = false # Set to true in production!
  }
}

# ─── Block ALL public access — CloudFront OAC handles serving ───
resource "aws_s3_bucket_public_access_block" "website" {
  bucket = aws_s3_bucket.website.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# ─── Enable Versioning (Version Control & Disaster Recovery) ────
resource "aws_s3_bucket_versioning" "website" {
  bucket = aws_s3_bucket.website.id

  versioning_configuration {
    status = "Enabled"
  }
}

# ─── Lifecycle Rule: Expire old versions after 30 days ──────────
resource "aws_s3_bucket_lifecycle_configuration" "website" {
  bucket = aws_s3_bucket.website.id

  # Depends on versioning being enabled first
  depends_on = [aws_s3_bucket_versioning.website]

  rule {
    id     = "expire-old-versions"
    status = "Enabled"

    filter {
      prefix = ""
    }

    noncurrent_version_expiration {
      noncurrent_days = 30
    }

    # Clean up incomplete multipart uploads
    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

# ─── Server-Side Encryption at Rest ─────────────────────────────
resource "aws_s3_bucket_server_side_encryption_configuration" "website" {
  bucket = aws_s3_bucket.website.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = true
  }
}

# ─── CORS (needed if your site makes cross-origin API calls) ────
resource "aws_s3_bucket_cors_configuration" "website" {
  bucket = aws_s3_bucket.website.id

  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["GET", "HEAD"]
    allowed_origins = ["*"]
    max_age_seconds = 3000
  }
}
