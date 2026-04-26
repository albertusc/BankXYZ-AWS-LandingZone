# ===================================
# AWS Providers Configuration
# Bank XYZ Landing Zone - Jakarta Region
# ===================================

terraform {
  required_version = ">= 1.0"
  
  required_providers {
    # Provider AWS standar untuk resource umum
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    
    # Provider AWS Cloud Control untuk AWS Control Tower
    # Control Tower menggunakan CloudFormation di belakang layar
    awscc = {
      source  = "hashicorp/awscc"
      version = "~> 0.70"
    }
    
    # Provider untuk membuat archive file Lambda
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
    
    # Provider untuk generate random strings
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

# Note: AWS provider is configured in main.tf to avoid duplication

# Provider AWS Cloud Control untuk Control Tower
# Control Tower hanya tersedia di region tertentu
# Kita tetap gunakan Jakarta untuk konsistensi
provider "awscc" {
  region = var.aws_region
}

# Provider Archive untuk membuat ZIP file Lambda functions
provider "archive" {
  # No configuration needed
}
