# Serverless Image Processor

A serverless, event-driven image processing pipeline built on AWS using Terraform and Python (Pillow). 

Whenever an image is uploaded to the source S3 bucket, it automatically triggers a Lambda function that processes the image—resizing, compressing, and converting formats—and saves the optimized variants to a destination S3 bucket.

---

## Architecture

![Architecture Diagram](assets/architecture.png)

1. **Upload**: An image is uploaded to the source (Upload) S3 bucket.
2. **Trigger**: S3 detects the upload and triggers the AWS Lambda function.
3. **Process**: The Lambda function (utilizing a Pillow library Layer) resizes the image (if it exceeds 4096px) and generates five optimized variants.
4. **Store**: Processed images are uploaded to the destination (Processed) S3 bucket with metadata linking them to the original.

---

## Generated Image Variants

For every uploaded image, the processor generates:
* **Compressed (`_compressed.jpg`)**: High-quality JPEG (Quality: 85) optimized for general use.
* **Low Quality (`_low.jpg`)**: Lightweight JPEG (Quality: 60) for low-bandwidth scenarios.
* **WebP (`_webp.webp`)**: Modern WebP format (Quality: 85) with excellent compression.
* **PNG (`_png.png`)**: Lossless PNG format.
* **Thumbnail (`_thumbnail.jpg`)**: A 300x300 pixel thumbnail (Quality: 80).

---

## Prerequisites

Before deploying, make sure you have:
* [AWS CLI](https://aws.amazon.com/cli/) installed and configured with appropriate credentials.
* [Terraform](https://www.terraform.io/) (v1.0.0+) installed.
* [Docker](https://www.docker.com/) installed and running (required to compile the Python Pillow library for AWS Lambda's Linux environment).

---

## Getting Started

### 1. Deploy the Application
A deployment script is provided to automate building the Lambda Layer via Docker, initializing Terraform, and deploying all resources:

```bash
# Make the deploy script executable (if on Linux/macOS)
chmod +x scripts/deploy.sh

# Run the deployment
./scripts/deploy.sh
```

Upon successful deployment, the script outputs the names of your created S3 buckets and Lambda function.

### 2. Upload an Image
Upload any JPEG, PNG, WEBP, BMP, or TIFF image to the upload bucket using the AWS CLI or AWS Console:

```bash
aws s3 cp your-image.jpg s3://<upload-bucket-name>/
```

### 3. Retrieve Processed Variants
List or download the processed images from the processed bucket:

```bash
aws s3 ls s3://<processed-bucket-name>/
```

---

## Cleanup

To avoid ongoing AWS charges, delete all resources:

1. **Empty both S3 buckets** (source and destination) via the AWS Console or AWS CLI.
2. Run the destruction script:

```bash
# Run the destroy script
./scripts/destroy.sh
```
