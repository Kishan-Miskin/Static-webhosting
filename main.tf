terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}

# ─────────────────────────────────────────────
# S3 Module
# ─────────────────────────────────────────────
module "s3_website" {
  source = "./modules/s3"

  bucket_name  = var.bucket_name
  project_name = var.project_name
  environment  = var.environment
}

# ─────────────────────────────────────────────
# CloudFront Module
# ─────────────────────────────────────────────
module "cloudfront" {
  source = "./modules/cloudfront"

  bucket_id                  = module.s3_website.bucket_id
  bucket_regional_domain_name = module.s3_website.bucket_regional_domain_name
  project_name               = var.project_name
  environment                = var.environment
  price_class                = var.cloudfront_price_class
  custom_domain              = var.custom_domain
  acm_certificate_arn        = var.acm_certificate_arn
}

# ─────────────────────────────────────────────
# Grant CloudFront OAC access to S3
# ─────────────────────────────────────────────
resource "aws_s3_bucket_policy" "website_policy" {
  bucket = module.s3_website.bucket_id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCloudFrontServicePrincipal"
        Effect = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Action   = "s3:GetObject"
        Resource = "${module.s3_website.bucket_arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = module.cloudfront.distribution_arn
          }
        }
      }
    ]
  })
}
