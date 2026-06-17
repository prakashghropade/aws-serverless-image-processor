# upload the images on the s3 bucket + Lambda triggers + Processes + Save to destination s3

# Random suffix for unique resource names
resource "random_id" "suffix" {
    byte_length = 4
}

# Local veriables used for the resouces we create below

locals {
  bucket_prefix  = "${var.project_name}-${var.environment}"
  upload_bucket_name = "${local.bucket_prefix}-upload-${random_id.suffix.hex}"
  destination_bucket_name = "${local.bucket_prefix}-destination-${random_id.suffix.hex}"
  lambda_fuction_name = "${var.project_name}-${var.environment}-processor"
}

#** S3 bucket for the uploading the original images ( SOURCE ) **
resource "aws_s3_bucket" "upload_bucket" {
    bucket = local.upload_bucket_name
}

# S3 bucket enabled versioning
resource "aws_s3_bucket_versioning" "upload_bucket" {
    bucket = aws_s3_bucket.upload_bucket.id

    versioning_configuration {
      status = "Enabled"
    }
}

# s3 bucket server side encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "upload_bucket" {

    bucket = aws_s3_bucket.upload_bucket.id

    rule {
      apply_server_side_encryption_by_default {
        sse_algorithm = "AES256"
      }
    }
}

# s3 bucket public access block
resource "aws_s3_bucket_public_access_block" "upload_bucket" {
    bucket = aws_s3_bucket.upload_bucket.id

    block_public_acls = true
    block_public_policy = true
    ignore_public_acls = true
    restrict_public_buckets = true
}

# ** S3 bucket for the process images ( DESTINATION ) **
resource "aws_s3_bucket" "process_bucket" {
    bucket = local.destination_bucket_name
}

# s3 bucket enabled versioning
resource "aws_s3_bucket_versioning" "process_bucket" {
    bucket = aws_s3_bucket.process_bucket.id

    versioning_configuration {
      status = "Enabled"
    }
  
}

# s3 bucket server side encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "process_bucket" {
    bucket = aws_s3_bucket.process_bucket.id

    rule {
        apply_server_side_encryption_by_default {
             sse_algorithm = "AES256"
        }
     
    }
  
}

# s3 bucket public acces block
resource "aws_s3_bucket_public_access_block" "process_bucket" {
    bucket = aws_s3_bucket.process_bucket.id

    block_public_acls = true
    block_public_policy = true
    ignore_public_acls = true
    restrict_public_buckets = true
}

#** IAM role and policies for the lambda function

# IAM ro for the lambda fuction
resource "aws_iam_role" "lambda_role" { 
    name = "${local.lambda_fuction_name}-role"

    assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
    })
}

# IAM policy for the Lambda function
resource "aws_iam_role_policy" "lambda_policy" {
    name = "${local.lambda_fuction_name}-policy"
    role = aws_iam_role.lambda_role.id

    policy = jsonencode({ 
        Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:${var.aws_region}:*:*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:GetObjectVersion"
        ]
        Resource = "${aws_s3_bucket.upload_bucket.arn}/*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:PutObjectAcl"
        ]
        Resource = "${aws_s3_bucket.process_bucket.arn}/*"
      }
    ]
    })
  
}


# Lambda layer ( Pillow )
resource "aws_lambda_layer_version" "pillow_layer" {
    filename = "${path.module}/pillow_layer.zip"
    layer_name = "${var.project_name}-pillow-layer"
    compatible_runtimes = ["python3.12"]
    description = "Pillow library for image processing"
}

# Lambda function ( Image Processor )

# Data source for the lambda fuction zip
data "archive_file" "lamdba_zip" {
    type = "zip"
    source_file = "${path.module}/../lambda/lambda_function.py"
    output_path = "${path.module}/lambda_function.zip"
}

# Lambda fuciton for the image processing
resource "aws_lambda_function" "image_processor" {
    filename = data.archive_file.lamdba_zip.output_path
    function_name = local.lambda_fuction_name
    role = aws_iam_role.lambda_role.arn
    handler = "lambda_function.lambda_handler"
    runtime = "python3.12"
    timeout = var.lambda_timeout
    memory_size = var.lambda_memmory_size

    layers = [aws_lambda_layer_version.pillow_layer.arn]

    environment {
      variables = {
        PROCESSED_BUCKET = aws_s3_bucket.process_bucket.id
        LOG_LEVEL        = "INFO"
      }
    }
  
}

# Cloudwatch log group for lambda
resource "aws_cloudwatch_log_group" "lamdba_processor" {
    name = "/aws/lambda/${local.lambda_fuction_name}"
    retention_in_days = 7
} 
 
# Lambda permission to be invoke by s3
resource "aws_lambda_permission" "allow_s3" {
    statement_id = "AllowInvocationFromS3"
    action = "lambda:InvokeFunction"
    function_name = aws_lambda_function.image_processor.function_name
    principal = "s3.amazonaws.com"
    source_arn = aws_s3_bucket.upload_bucket.arn
}

# S3 bucket notification to trigger lambda
resource "aws_s3_bucket_notification" "upload_bucket_notification" {
    bucket = aws_s3_bucket.upload_bucket.id

    lambda_function {
        lambda_function_arn = aws_lambda_function.image_processor.arn
        events = ["s3:ObjectCreated:*"]
    }

    depends_on = [ aws_lambda_permission.allow_s3 ]
  
}