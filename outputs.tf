output "website_url" {
  description = "CloudFront distribution URL (your website is live here)"
  value       = "https://${module.cloudfront.distribution_domain_name}"
}

output "cloudfront_distribution_id" {
  description = "CloudFront Distribution ID (needed for cache invalidation)"
  value       = module.cloudfront.distribution_id
}

output "cloudfront_distribution_arn" {
  description = "CloudFront Distribution ARN"
  value       = module.cloudfront.distribution_arn
}

output "s3_bucket_name" {
  description = "S3 Bucket Name (for deploying files)"
  value       = module.s3_website.bucket_id
}

output "s3_bucket_arn" {
  description = "S3 Bucket ARN"
  value       = module.s3_website.bucket_arn
}

output "deploy_command" {
  description = "AWS CLI command to deploy your website files"
  value       = "aws s3 sync ./website s3://${module.s3_website.bucket_id} --delete"
}

output "invalidate_command" {
  description = "AWS CLI command to invalidate CloudFront cache after deployment"
  value       = "aws cloudfront create-invalidation --distribution-id ${module.cloudfront.distribution_id} --paths '/*'"
}
