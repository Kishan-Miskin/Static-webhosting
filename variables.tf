variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name of the project (used for resource naming and tagging)"
  type        = string
  default     = "personal-website"
}

variable "environment" {
  description = "Deployment environment (e.g., dev, staging, prod)"
  type        = string
  default     = "prod"
}

variable "bucket_name" {
  description = "Globally unique S3 bucket name for the website"
  type        = string
  # Override this in terraform.tfvars
}

variable "cloudfront_price_class" {
  description = "CloudFront price class. Options: PriceClass_All, PriceClass_200, PriceClass_100"
  type        = string
  default     = "PriceClass_100" # Cheapest — US, Canada, Europe only
}

variable "custom_domain" {
  description = "Optional: Custom domain (e.g., www.example.com). Leave empty to use CloudFront URL."
  type        = string
  default     = ""
}

variable "acm_certificate_arn" {
  description = "Optional: ACM certificate ARN for custom domain (must be in us-east-1)"
  type        = string
  default     = ""
}
