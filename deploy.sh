#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────
# deploy.sh — Build, sync, and invalidate CloudFront cache
# Usage: ./deploy.sh [--plan-only]
# ─────────────────────────────────────────────────────────────────
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
log()  { echo -e "${BLUE}[deploy]${NC} $1"; }
ok()   { echo -e "${GREEN}[  ok  ]${NC} $1"; }
warn() { echo -e "${YELLOW}[ warn ]${NC} $1"; }
err()  { echo -e "${RED}[ err  ]${NC} $1"; exit 1; }

# ── Pre-flight checks ──────────────────────────────────────────
command -v terraform &>/dev/null || err "terraform not found. Install from https://developer.hashicorp.com/terraform/install"
command -v aws       &>/dev/null || err "aws CLI not found. Install from https://aws.amazon.com/cli/"

[ -f terraform.tfvars ] || err "terraform.tfvars not found. Copy terraform.tfvars.example and fill in your values."

# ── Parse arguments ────────────────────────────────────────────
PLAN_ONLY=false
for arg in "$@"; do
  [[ "$arg" == "--plan-only" ]] && PLAN_ONLY=true
done

# ── Terraform Init & Apply ─────────────────────────────────────
log "Initialising Terraform..."
terraform init -upgrade -input=false

log "Validating configuration..."
terraform validate

log "Planning..."
terraform plan -out=tfplan -input=false

if [ "$PLAN_ONLY" = true ]; then
  ok "Plan complete (--plan-only mode). Exiting."
  rm -f tfplan
  exit 0
fi

log "Applying..."
terraform apply -auto-approve tfplan
rm -f tfplan

# ── Read Terraform outputs ─────────────────────────────────────
BUCKET_NAME=$(terraform output -raw s3_bucket_name)
DIST_ID=$(terraform output -raw cloudfront_distribution_id)
WEBSITE_URL=$(terraform output -raw website_url)

ok "Infrastructure ready."
log "Bucket: $BUCKET_NAME"
log "Distribution: $DIST_ID"
log "URL: $WEBSITE_URL"

# ── Sync website files to S3 ──────────────────────────────────
log "Syncing website files to S3..."

# HTML: no cache (always fresh)
aws s3 sync ./website "s3://$BUCKET_NAME" \
  --delete \
  --exclude "*" \
  --include "*.html" \
  --cache-control "no-cache, no-store, must-revalidate" \
  --content-type "text/html; charset=utf-8"

# CSS: 1 year cache
aws s3 sync ./website "s3://$BUCKET_NAME" \
  --exclude "*" \
  --include "*.css" \
  --cache-control "public, max-age=31536000, immutable" \
  --content-type "text/css"

# JS: 1 year cache
aws s3 sync ./website "s3://$BUCKET_NAME" \
  --exclude "*" \
  --include "*.js" \
  --cache-control "public, max-age=31536000, immutable" \
  --content-type "application/javascript"

# Images: 30 day cache
aws s3 sync ./website "s3://$BUCKET_NAME" \
  --exclude "*" \
  --include "*.png" --include "*.jpg" --include "*.jpeg" \
  --include "*.gif" --include "*.svg" --include "*.webp" \
  --include "*.ico" \
  --cache-control "public, max-age=2592000"

# Everything else (fonts, manifests, etc.)
aws s3 sync ./website "s3://$BUCKET_NAME" \
  --exclude "*.html" --exclude "*.css" --exclude "*.js" \
  --exclude "*.png" --exclude "*.jpg" --exclude "*.jpeg" \
  --exclude "*.gif" --exclude "*.svg" --exclude "*.webp" --exclude "*.ico"

ok "Files synced."

# ── Invalidate CloudFront cache ────────────────────────────────
log "Invalidating CloudFront cache..."
INVALIDATION_ID=$(aws cloudfront create-invalidation \
  --distribution-id "$DIST_ID" \
  --paths "/*" \
  --query 'Invalidation.Id' \
  --output text)

ok "Invalidation created: $INVALIDATION_ID"
warn "CloudFront propagation takes ~1-2 minutes."

echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}  ✓ Deployment complete!${NC}"
echo -e "${GREEN}  Your site: $WEBSITE_URL${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
