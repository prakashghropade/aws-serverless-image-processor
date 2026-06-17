variable "aws_region" {
    type = string
    description = "AWS region for resources"
    default = "ap-south-1"
}

variable "environment" {
    type = string
    description = "Envirionment of the project"
    default = "dev"  
}

variable "project_name" {
    type = string
    description = "Name of the project"
    default = "image-processing"
}

variable "lambda_timeout" {
    description = "Lambda function timeout in seconds"
    type = number
    default = 60
}

variable "lambda_memmory_size" {
    description = "Lambd function memory size in MB"
    type = number
    default = 1024
}

variable "allowed_origins" {
    description = "Allowed CORS origins"
    type = list(string)
    default = ["*"]
}