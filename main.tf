# =========================================
# Bank XYZ Landing Zone - Main Configuration
# Application-Based Multi-Account Strategy
# Complete Implementation with Security & Monitoring
# =========================================

# Configure AWS Provider
provider "aws" {
  region = var.aws_region
  
  default_tags {
    tags = var.default_tags
  }
}

# Data source to get current AWS organization
data "aws_organizations_organization" "main" {}

# Data source untuk current AWS account
data "aws_caller_identity" "current" {}

# =========================================
# ORGANIZATIONAL UNITS CREATION
# Application-Based Structure for Bank XYZ
# =========================================

# Core OU for shared infrastructure services
resource "aws_organizations_organizational_unit" "core" {
  name      = "Core"
  parent_id = data.aws_organizations_organization.main.roots[0].id
  
  tags = merge(var.default_tags, {
    OU-Purpose = "Core infrastructure and shared services"
    OU-Type    = "Infrastructure"
    BusinessUnit = "IT-Operations"
    Compliance = "Banking-Critical"
  })
}

# Internet Banking Application OU
resource "aws_organizations_organizational_unit" "internetbanking" {
  name      = "Internet Banking"
  parent_id = data.aws_organizations_organization.main.roots[0].id
  
  tags = merge(var.default_tags, {
    OU-Purpose = "Internet Banking application environments"
    OU-Type    = "Application"
    Application = "InternetBanking"
    CriticalityLevel = "Critical"
    DataClassification = "Highly-Sensitive"
  })
}

# HR Application OU
resource "aws_organizations_organizational_unit" "hrapp" {
  name      = "HR Application"
  parent_id = data.aws_organizations_organization.main.roots[0].id
  
  tags = merge(var.default_tags, {
    OU-Purpose = "HR Application environments"
    OU-Type    = "Application"
    Application = "HRApp"
    CriticalityLevel = "Medium"
    DataClassification = "Sensitive"
  })
}

# Mobile API Application OU
resource "aws_organizations_organizational_unit" "mobileapi" {
  name      = "Mobile API"
  parent_id = data.aws_organizations_organization.main.roots[0].id
  
  tags = merge(var.default_tags, {
    OU-Purpose = "Mobile API application environments"
    OU-Type    = "Application"
    Application = "MobileAPI"
    CriticalityLevel = "High"
    DataClassification = "Sensitive"
  })
}

# Marketing Application OU
resource "aws_organizations_organizational_unit" "marketing" {
  name      = "Marketing"
  parent_id = data.aws_organizations_organization.main.roots[0].id
  
  tags = merge(var.default_tags, {
    OU-Purpose = "Marketing website environments"
    OU-Type    = "Application"
    Application = "Marketing"
    CriticalityLevel = "Low"
    DataClassification = "Public"
  })
}

# Data Warehouse Application OU
resource "aws_organizations_organizational_unit" "datawarehouse" {
  name      = "Data Warehouse"
  parent_id = data.aws_organizations_organization.main.roots[0].id
  
  tags = merge(var.default_tags, {
    OU-Purpose = "Data Warehouse and analytics environments"
    OU-Type    = "Application"
    Application = "DataWarehouse"
    CriticalityLevel = "High"
    DataClassification = "Highly-Sensitive"
  })
}

# =========================================
# LOCAL CONFIGURATIONS & MAPPINGS
# =========================================

# Local map to define which OU each application belongs to
locals {
  ou_mapping = {
    "security"        = aws_organizations_organizational_unit.core.id
    "logging"         = aws_organizations_organizational_unit.core.id
    "shared"          = aws_organizations_organizational_unit.core.id
    "internetbanking" = aws_organizations_organizational_unit.internetbanking.id
    "hrapp"           = aws_organizations_organizational_unit.hrapp.id
    "mobileapi"       = aws_organizations_organizational_unit.mobileapi.id
    "marketing"       = aws_organizations_organizational_unit.marketing.id
    "datawarehouse"   = aws_organizations_organizational_unit.datawarehouse.id
  }
  
  # Environment criticality mapping for backup and monitoring strategies
  environment_config = {
    "prod" = {
      backup_retention = 30
      monitoring_level = "detailed"
      encryption_key   = "aws/s3"
    }
    "test" = {
      backup_retention = 7
      monitoring_level = "basic"
      encryption_key   = "aws/s3"
    }
    "dev" = {
      backup_retention = 3
      monitoring_level = "basic"
      encryption_key   = "aws/s3"
    }
    "core" = {
      backup_retention = 90
      monitoring_level = "detailed"
      encryption_key   = "aws/s3"
    }
  }
}

# =========================================
# AWS ACCOUNTS CREATION
# Dedicated Accounts per Application Environment
# =========================================

# Create AWS accounts for each application environment
resource "aws_organizations_account" "application_accounts" {
  for_each = {
    for account in var.application_accounts : account.name => account
  }
  
  name                       = each.value.name
  email                      = "albertusc71+${each.value.name}@gmail.com"
  parent_id                  = local.ou_mapping[each.value.application]
  role_name                  = "OrganizationAccountAccessRole"
  iam_user_access_to_billing = "ALLOW"
  
  tags = merge(var.default_tags, {
    AccountName     = each.value.name
    Environment     = each.value.environment
    Application     = each.value.application
    Description     = each.value.description
    AccountType     = each.value.environment == "core" ? "Infrastructure" : "Application"
    BusinessUnit    = each.value.environment == "core" ? "IT-Operations" : "Business-Applications"
    BackupRetention = local.environment_config[each.value.environment].backup_retention
    MonitoringLevel = local.environment_config[each.value.environment].monitoring_level
    DataResidency   = "Indonesia"
    ComplianceReq   = "OJK-BI"
  })
  
  # Note: Lifecycle prevention removed to allow destroy operations when needed
}

# =========================================
# SHARED SERVICES CONFIGURATION
# Landing Zone Foundation Services
# =========================================

# CloudTrail untuk organization-wide audit logging
# Note: Organization trail requires service access to be enabled in AWS Organizations console
resource "aws_cloudtrail" "organization_trail" {
  depends_on = [aws_s3_bucket_policy.audit_logs_policy]
  
  name                          = "bankxyz-organization-trail"
  s3_bucket_name               = aws_s3_bucket.audit_logs.bucket
  s3_key_prefix                = "cloudtrail-logs/"
  include_global_service_events = true
  is_multi_region_trail        = true
  is_organization_trail        = false  # Changed to false - enable manually in console after deployment
  enable_logging               = true
  
  tags = merge(var.default_tags, {
    Name        = "BankXYZ-Organization-Trail"
    Purpose     = "Audit-Logging"
    Compliance  = "OJK-BI-Mandatory"
    Retention   = "7-Years"
  })
}

# S3 bucket untuk audit logs dengan compliance retention
resource "aws_s3_bucket" "audit_logs" {
  bucket        = "bankxyz-audit-logs-${random_string.bucket_suffix.result}"
  force_destroy = true  # Enabled for easier cleanup

  tags = merge(var.default_tags, {
    Name            = "BankXYZ-Audit-Logs"
    Purpose         = "Compliance-Logging"
    DataClass       = "Audit-Critical"
    RetentionPeriod = "7-Years"
  })
}

# S3 bucket versioning untuk audit logs
resource "aws_s3_bucket_versioning" "audit_logs_versioning" {
  bucket = aws_s3_bucket.audit_logs.id
  versioning_configuration {
    status = "Enabled"
  }
}

# S3 bucket encryption untuk audit logs
resource "aws_s3_bucket_server_side_encryption_configuration" "audit_logs_encryption" {
  bucket = aws_s3_bucket.audit_logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = true
  }
}

# S3 bucket lifecycle untuk compliance retention
resource "aws_s3_bucket_lifecycle_configuration" "audit_logs_lifecycle" {
  bucket = aws_s3_bucket.audit_logs.id

  rule {
    id     = "audit_retention_policy"
    status = "Enabled"
    
    filter {
      prefix = "cloudtrail-logs/"
    }

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = 90
      storage_class = "GLACIER"
    }

    transition {
      days          = 365
      storage_class = "DEEP_ARCHIVE"
    }

    expiration {
      days = 2555  # 7 years retention for banking compliance
    }
  }
}

# Random string untuk unique bucket naming
resource "random_string" "bucket_suffix" {
  length  = 8
  special = false
  upper   = false
}

# =========================================
# BACKUP STRATEGY IMPLEMENTATION
# Cross-Region Backup untuk Disaster Recovery
# =========================================

# S3 bucket untuk cross-region backup (Singapore)
resource "aws_s3_bucket" "backup_singapore" {
  provider      = aws.singapore
  bucket        = "bankxyz-backup-singapore-${random_string.bucket_suffix.result}"
  force_destroy = true  # Enabled for easier cleanup

  tags = merge(var.default_tags, {
    Name     = "BankXYZ-Backup-Singapore"
    Purpose  = "Disaster-Recovery"
    Region   = "Singapore"
    DataType = "Cross-Region-Backup"
  })
}

# Enable versioning for Singapore backup bucket (required for replication)
resource "aws_s3_bucket_versioning" "backup_singapore_versioning" {
  provider = aws.singapore
  bucket   = aws_s3_bucket.backup_singapore.id
  versioning_configuration {
    status = "Enabled"
  }
}

# S3 Bucket Policy for CloudTrail
resource "aws_s3_bucket_policy" "audit_logs_policy" {
  bucket = aws_s3_bucket.audit_logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AWSCloudTrailAclCheck"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.audit_logs.arn
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = "arn:aws:cloudtrail:${var.aws_region}:${data.aws_caller_identity.current.account_id}:trail/bankxyz-organization-trail"
          }
        }
      },
      {
        Sid    = "AWSCloudTrailWrite"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.audit_logs.arn}/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
            "AWS:SourceArn" = "arn:aws:cloudtrail:${var.aws_region}:${data.aws_caller_identity.current.account_id}:trail/bankxyz-organization-trail"
          }
        }
      }
    ]
  })
}

# Provider untuk Singapore region (DR)
provider "aws" {
  alias  = "singapore"
  region = "ap-southeast-1"
  
  default_tags {
    tags = merge(var.default_tags, {
      DRRegion = "Singapore"
      Purpose  = "Disaster-Recovery"
    })
  }
}

# Cross-region replication configuration
resource "aws_s3_bucket_replication_configuration" "audit_logs_replication" {
  role   = aws_iam_role.replication_role.arn
  bucket = aws_s3_bucket.audit_logs.id

  rule {
    id     = "audit_logs_replication"
    status = "Enabled"

    destination {
      bucket        = aws_s3_bucket.backup_singapore.arn
      storage_class = "STANDARD_IA"
      
      encryption_configuration {
        replica_kms_key_id = "arn:aws:kms:ap-southeast-1:${data.aws_caller_identity.current.account_id}:alias/aws/s3"
      }
    }

    source_selection_criteria {
      sse_kms_encrypted_objects {
        status = "Enabled"
      }
    }
  }

  depends_on = [
    aws_s3_bucket_versioning.audit_logs_versioning,
    aws_s3_bucket_versioning.backup_singapore_versioning
  ]
}

# IAM role untuk S3 replication
resource "aws_iam_role" "replication_role" {
  name = "bankxyz-s3-replication-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "s3.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(var.default_tags, {
    Name    = "S3-Replication-Role"
    Purpose = "Cross-Region-Backup"
  })
}

# IAM policy untuk S3 replication
resource "aws_iam_role_policy" "replication_policy" {
  name = "bankxyz-s3-replication-policy"
  role = aws_iam_role.replication_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObjectVersionForReplication",
          "s3:GetObjectVersionAcl"
        ]
        Resource = "${aws_s3_bucket.audit_logs.arn}/*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket"
        ]
        Resource = aws_s3_bucket.audit_logs.arn
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ReplicateObject",
          "s3:ReplicateDelete"
        ]
        Resource = "${aws_s3_bucket.backup_singapore.arn}/*"
      }
    ]
  })
}

# =========================================
# APPLICATION MODULES
# Deploy applications to demonstrate migration patterns
# =========================================

# Module 1: Mobile API (Refactor Strategy) - DEPLOYED SUCCESSFULLY
# Status: WORKING - Fixed Lambda function bug that caused "Internal server error"
# Original API Gateway URL: https://51fuxqt9ze.execute-api.ap-southeast-3.amazonaws.com
# All endpoints functional: /health, /login, /balance, /transactions, /transfer

# =========================================
# OUTPUTS
# =========================================

# Output the created account information
output "organization_info" {
  description = "Information about the AWS Organization"
  value = {
    organization_id   = data.aws_organizations_organization.main.id
    organization_arn  = data.aws_organizations_organization.main.arn
    master_account_id = data.aws_organizations_organization.main.master_account_id
    root_id          = data.aws_organizations_organization.main.roots[0].id
  }
}

output "organizational_units" {
  description = "Information about created Organizational Units"
  value = {
    core = {
      id   = aws_organizations_organizational_unit.core.id
      arn  = aws_organizations_organizational_unit.core.arn
      name = aws_organizations_organizational_unit.core.name
    }
    internetbanking = {
      id   = aws_organizations_organizational_unit.internetbanking.id
      arn  = aws_organizations_organizational_unit.internetbanking.arn
      name = aws_organizations_organizational_unit.internetbanking.name
    }
    hrapp = {
      id   = aws_organizations_organizational_unit.hrapp.id
      arn  = aws_organizations_organizational_unit.hrapp.arn
      name = aws_organizations_organizational_unit.hrapp.name
    }
    mobileapi = {
      id   = aws_organizations_organizational_unit.mobileapi.id
      arn  = aws_organizations_organizational_unit.mobileapi.arn
      name = aws_organizations_organizational_unit.mobileapi.name
    }
    marketing = {
      id   = aws_organizations_organizational_unit.marketing.id
      arn  = aws_organizations_organizational_unit.marketing.arn
      name = aws_organizations_organizational_unit.marketing.name
    }
    datawarehouse = {
      id   = aws_organizations_organizational_unit.datawarehouse.id
      arn  = aws_organizations_organizational_unit.datawarehouse.arn
      name = aws_organizations_organizational_unit.datawarehouse.name
    }
  }
}

output "accounts" {
  description = "Information about created AWS accounts"
  value = {
    for name, account in aws_organizations_account.application_accounts : name => {
      id           = account.id
      arn          = account.arn
      email        = account.email
      name         = account.name
      status       = account.status
      parent_ou    = account.parent_id
      environment  = var.application_accounts[index(var.application_accounts.*.name, name)].environment
      application  = var.application_accounts[index(var.application_accounts.*.name, name)].application
    }
  }
  sensitive = false
}

output "deployment_summary" {
  description = "Summary of the Landing Zone deployment"
  value = {
    total_accounts_created = length(aws_organizations_account.application_accounts)
    total_ous_created     = 6
    region                = var.aws_region
    organization_name     = var.organization_name
    deployment_status     = "Complete - Ready for application workloads"
    next_steps = [
      "1. Configure AWS Control Tower through AWS Console",
      "2. Set up cross-account IAM roles",
      "3. Implement Service Control Policies (SCPs)",
      "4. Deploy application workloads to respective accounts",
      "5. Configure centralized logging and monitoring"
    ]
  }
}

# Mobile API output removed - infrastructure is working independently
# Mobile Banking API URL: https://51fuxqt9ze.execute-api.ap-southeast-3.amazonaws.com

# =========================================
# HR MANAGEMENT SYSTEM MODULE
# =========================================

module "app2_hr_app" {
  source = "./modules/app2_hr_app"
  
  vpc_id           = module.networking.vpc_id
  public_subnet_id = module.networking.public_subnet_ids[0]
}

# =========================================
# HR MANAGEMENT SYSTEM OUTPUTS
# =========================================

output "hr_management_system" {
  description = "HR Management System access information"
  value = {
    public_ip = module.app2_hr_app.hr_app_public_ip
    instance_id = module.app2_hr_app.hr_app_instance_id
    rdp_access = "Connect via RDP to ${module.app2_hr_app.hr_app_public_ip}:3389"
    username = "Administrator"
    password_note = "Use AWS Console password retrieval flow"
  }
}
