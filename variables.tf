# =======================================
# Variables for Bank XYZ Landing Zone
# Application-Based Multi-Account Setup
# =======================================

variable "organization_name" {
  description = "Name of the AWS Organization"
  type        = string
  default     = "Bank XYZ Indonesia"
}

variable "organization_email" {
  description = "Email address for the organization root account"
  type        = string
}

variable "management_account_name" {
  description = "Name for the management account"
  type        = string
  default     = "BankXYZ-Management"
}

variable "management_account_email" {
  description = "Email address for the management account"
  type        = string
}

variable "application_accounts" {
  description = "List of AWS accounts to create for different applications"
  type = list(object({
    name        = string
    environment = string
    application = string
    description = string
  }))
  
  validation {
    condition     = length(var.application_accounts) >= 0 && length(var.application_accounts) <= 25
    error_message = "Application accounts must be between 0 and 25 accounts."
  }
  
  validation {
    condition = alltrue([
      for account in var.application_accounts : 
      contains(["dev", "test", "prod", "core"], account.environment)
    ])
    error_message = "Environment must be one of: dev, test, prod, core."
  }
  
  validation {
    condition = alltrue([
      for account in var.application_accounts : 
      contains(["internetbanking", "hrapp", "mobileapi", "marketing", "datawarehouse", "security", "logging", "shared"], account.application)
    ])
    error_message = "Application must be one of the defined applications."
  }
}

variable "aws_region" {
  description = "AWS region for resource deployment"
  type        = string
  default     = "ap-southeast-3"
  
  validation {
    condition     = var.aws_region == "ap-southeast-3"
    error_message = "This configuration is optimized for Jakarta region (ap-southeast-3) for Indonesian banking compliance."
  }
}

variable "dr_region" {
  description = "Disaster recovery region for backup and failover"
  type        = string
  default     = "ap-southeast-1"
  
  validation {
    condition     = var.dr_region == "ap-southeast-1"
    error_message = "DR region should be Singapore (ap-southeast-1) for regional compliance and latency optimization."
  }
}

variable "enable_cross_region_backup" {
  description = "Enable cross-region backup for disaster recovery"
  type        = bool
  default     = true
}

variable "backup_retention_days" {
  description = "Number of days to retain backups"
  type        = map(number)
  default = {
    prod = 30
    test = 7
    dev  = 3
    core = 90
  }
}

variable "default_tags" {
  description = "Default tags to apply to all resources"
  type        = map(string)
  default = {
    Project      = "BankXYZ-LandingZone"
    ManagedBy    = "Terraform"
    Organization = "Bank XYZ Indonesia"
  }
}
