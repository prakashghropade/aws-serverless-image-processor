#!/bin/bash
set -e

# make sure your bucket are empty  before destroying

echo "Destroying Image Processor Application..."

# get the  directory where the script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd )"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd )"

# check if the Terraform is installed
if ! command -v terraform "" >/dev/null; then
    echo "Terraform is not installed. Please install it first."
    exit 1
fi

cd "$PROJECT_DIR/terraform"

# Destroy Terraform resources
echo "🔥 Destroying Terraform resources..."
terraform destroy -auto-approve

echo "✅ All resources destroyed successfully!"