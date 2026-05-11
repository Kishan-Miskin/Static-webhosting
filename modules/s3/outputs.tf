output "bucket_id" {
  description = "S3 Bucket ID (name)"
  value       = aws_s3_bucket.website.id
}

output "bucket_arn" {
  description = "S3 Bucket ARN"
  value       = aws_s3_bucket.website.arn
}

output "bucket_regional_domain_name" {
  description = "S3 Bucket regional domain name (for CloudFront origin)"
  value       = aws_s3_bucket.website.bucket_regional_domain_name
}
