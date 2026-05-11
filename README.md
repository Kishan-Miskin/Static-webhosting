# Personal Website — S3 + CloudFront (Terraform)

Deploys a static personal website to AWS using the architecture:

```
Users → CloudFront CDN (Edge Caching) → S3 Bucket (private, OAC)
                                               └── S3 Versioning (Disaster Recovery)
```

## Architecture

| Component | Purpose |
|---|---|
| **S3 Bucket** | Private origin — stores all website files |
| **S3 Versioning** | Version control & disaster recovery for every file |
| **CloudFront OAC** | Origin Access Control — only CloudFront can read S3 |
| **CloudFront CDN** | Global edge caching, HTTPS, HTTP/3, compression |
| **Security Headers** | HSTS, CSP, X-Frame-Options, XSS protection |
| **Cache Policy** | HTML: no-cache · CSS/JS: 1-year immutable |

---

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) ≥ 1.5
- [AWS CLI](https://aws.amazon.com/cli/) configured (`aws configure`)
- An AWS account with permissions for S3, CloudFront, IAM

---

## Quick Start

### 1. Clone and configure

```bash
git clone <your-repo>
cd s3-website-terraform

# Copy and edit the variables file
cp terraform.tfvars.example terraform.tfvars
nano terraform.tfvars          # Set your bucket_name (must be globally unique)
```

### 2. Deploy everything

```bash
chmod +x deploy.sh
./deploy.sh
```

This will:
1. Run `terraform init` + `terraform apply` to create all AWS resources
2. Sync your `./website` folder to S3 with correct cache headers
3. Invalidate the CloudFront cache
4. Print your live website URL

### 3. Visit your site

The script outputs your CloudFront URL at the end:
```
✓ Deployment complete!
  Your site: https://d1234abcd.cloudfront.net
```

---

## Project Structure

```
.
├── main.tf                     # Root: wires modules together, S3 bucket policy
├── variables.tf                # All input variables
├── outputs.tf                  # Useful outputs (URL, bucket name, etc.)
├── terraform.tfvars.example    # Copy → terraform.tfvars and fill in values
├── deploy.sh                   # One-command deploy script
│
├── modules/
│   ├── s3/
│   │   ├── main.tf             # S3 bucket, versioning, encryption, CORS
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── cloudfront/
│       ├── main.tf             # OAC, distribution, cache policy, security headers
│       ├── variables.tf
│       └── outputs.tf
│
└── website/                    # Your website files (edit these!)
    ├── index.html              # Main page
    └── 404.html                # Error page
```

---

## Customising the Website

Edit files in `./website/`. After changes, re-deploy:

```bash
# Re-sync files and bust cache (no terraform re-apply needed)
BUCKET=$(terraform output -raw s3_bucket_name)
DIST=$(terraform output -raw cloudfront_distribution_id)

aws s3 sync ./website s3://$BUCKET --delete
aws cloudfront create-invalidation --distribution-id $DIST --paths '/*'
```

Or just run `./deploy.sh` again (it's idempotent).

---

## Custom Domain (Optional)

1. Register a domain in Route 53 (or any registrar)
2. Request an ACM certificate **in us-east-1** (required for CloudFront):
   ```bash
   aws acm request-certificate \
     --domain-name www.yourdomain.com \
     --validation-method DNS \
     --region us-east-1
   ```
3. Validate the certificate (add the DNS records ACM provides)
4. Add to `terraform.tfvars`:
   ```hcl
   custom_domain       = "www.yourdomain.com"
   acm_certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/..."
   ```
5. Run `./deploy.sh` again
6. Add a CNAME record pointing `www.yourdomain.com` → your CloudFront domain

---

## Estimated AWS Costs

| Service | Free Tier | Typical Monthly (low traffic) |
|---|---|---|
| S3 Storage | 5 GB | ~$0.02/GB |
| S3 Requests | 20k GET | ~$0.0004/1k |
| CloudFront | 1 TB transfer | ~$0.0085/GB |
| **Total** | — | **< $1/month** for a personal site |

---

## Disaster Recovery

S3 versioning is enabled. To restore a previous version of a file:

```bash
# List versions
aws s3api list-object-versions --bucket YOUR_BUCKET --prefix index.html

# Restore a specific version
aws s3api copy-object \
  --bucket YOUR_BUCKET \
  --copy-source "YOUR_BUCKET/index.html?versionId=VERSION_ID" \
  --key index.html
```

---

## Tear Down

```bash
# Remove all AWS resources (WARNING: this deletes your S3 bucket and all files)
terraform destroy
```
