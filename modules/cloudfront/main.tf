# ─────────────────────────────────────────────
# CloudFront Distribution with OAC
# ─────────────────────────────────────────────

# Origin Access Control (OAC) — replaces legacy OAI
# This allows CloudFront to securely access the private S3 bucket
resource "aws_cloudfront_origin_access_control" "website" {
  name                              = "${var.project_name}-${var.environment}-oac"
  description                       = "OAC for ${var.project_name} S3 bucket"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# ─── CloudFront Cache Policy (optimized for static sites) ───────
resource "aws_cloudfront_cache_policy" "website" {
  name        = "${var.project_name}-${var.environment}-cache-policy"
  comment     = "Cache policy for static website"
  default_ttl = 86400    # 1 day default
  max_ttl     = 31536000 # 1 year max
  min_ttl     = 0

  parameters_in_cache_key_and_forwarded_to_origin {
    cookies_config {
      cookie_behavior = "none"
    }
    headers_config {
      header_behavior = "none"
    }
    query_strings_config {
      query_string_behavior = "none"
    }
    enable_accept_encoding_brotli = true
    enable_accept_encoding_gzip   = true
  }
}

# ─── CloudFront Response Headers Policy (security headers) ──────
resource "aws_cloudfront_response_headers_policy" "website" {
  name    = "${var.project_name}-${var.environment}-security-headers"
  comment = "Security headers for ${var.project_name}"

  security_headers_config {
    content_security_policy {
      content_security_policy = "default-src 'self'; img-src 'self' data: https:; style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; font-src 'self' https://fonts.gstatic.com; script-src 'self'"
      override                = true
    }
    content_type_options {
      override = true
    }
    frame_options {
      frame_option = "DENY"
      override     = true
    }
    referrer_policy {
      referrer_policy = "strict-origin-when-cross-origin"
      override        = true
    }
    strict_transport_security {
      access_control_max_age_sec = 31536000
      include_subdomains         = true
      preload                    = true
      override                   = true
    }
    xss_protection {
      mode_block = true
      protection = true
      override   = true
    }
  }
}

# ─── CloudFront Distribution ─────────────────────────────────────
resource "aws_cloudfront_distribution" "website" {
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "${var.project_name} - ${var.environment}"
  default_root_object = "index.html"
  price_class         = var.price_class
  http_version        = "http2and3"

  # ── Origin: S3 Bucket via OAC ──────────────────────────────────
  origin {
    domain_name              = var.bucket_regional_domain_name
    origin_id                = "S3-${var.bucket_id}"
    origin_access_control_id = aws_cloudfront_origin_access_control.website.id
  }

  # ── Default Cache Behavior ──────────────────────────────────────
  default_cache_behavior {
    target_origin_id       = "S3-${var.bucket_id}"
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    compress               = true

    cache_policy_id            = aws_cloudfront_cache_policy.website.id
    response_headers_policy_id = aws_cloudfront_response_headers_policy.website.id
  }

  # ── Custom Error Pages (SPA-friendly 404 handling) ─────────────
  custom_error_response {
    error_code            = 403
    response_code         = 200
    response_page_path    = "/index.html"
    error_caching_min_ttl = 10
  }

  custom_error_response {
    error_code            = 404
    response_code         = 404
    response_page_path    = "/404.html"
    error_caching_min_ttl = 10
  }

  # ── Geo Restrictions (none by default) ─────────────────────────
  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  # ── SSL/TLS Certificate ─────────────────────────────────────────
  viewer_certificate {
    # Use custom domain cert if provided, otherwise use default CloudFront cert
    acm_certificate_arn      = var.custom_domain != "" && var.acm_certificate_arn != "" ? var.acm_certificate_arn : null
    ssl_support_method       = var.custom_domain != "" && var.acm_certificate_arn != "" ? "sni-only" : null
    minimum_protocol_version = var.custom_domain != "" && var.acm_certificate_arn != "" ? "TLSv1.2_2021" : null
    cloudfront_default_certificate = var.custom_domain == "" || var.acm_certificate_arn == ""
  }

  # ── Custom Domain Aliases ───────────────────────────────────────
  aliases = var.custom_domain != "" ? [var.custom_domain] : []

  # ── WAF (optional — uncomment to add AWS WAF protection) ────────
  # web_acl_id = aws_wafv2_web_acl.website.arn
}
