# ===================================
# App4: Data Warehouse Module
# Serverless Analytics dengan S3 + Glue + Athena
# Alternative hemat biaya untuk Amazon Redshift
# ===================================

# Variables
variable "project_name" {
  description = "Nama project"
  type        = string
}

variable "environment" {
  description = "Environment (prod)"
  type        = string
  default     = "prod"
}

# Random suffix untuk unique bucket names
resource "random_id" "bucket_suffix" {
  byte_length = 8
}

# ===================================
# S3 DATA LAKE BUCKETS
# ===================================

# S3 Bucket untuk Raw Data (Bronze Layer)
resource "aws_s3_bucket" "raw_data" {
  bucket = "${var.project_name}-${var.environment}-raw-data-${random_id.bucket_suffix.hex}"

  tags = {
    Name        = "${var.project_name}-${var.environment}-raw-data"
    Application = "DataWarehouse"
    Component   = "DataLake"
    DataLayer   = "Bronze"  # Raw data
    Environment = var.environment
    Simulation  = "true"
    # Cost optimization
    Purpose     = "Redshift-Alternative"
    CostSaving  = "S3-vs-Redshift-Storage"
  }
}

# S3 Bucket untuk Processed Data (Silver Layer)
resource "aws_s3_bucket" "processed_data" {
  bucket = "${var.project_name}-${var.environment}-processed-data-${random_id.bucket_suffix.hex}"

  tags = {
    Name        = "${var.project_name}-${var.environment}-processed-data"
    Application = "DataWarehouse"
    Component   = "DataLake"
    DataLayer   = "Silver"  # Cleaned and processed data
    Environment = var.environment
    Simulation  = "true"
  }
}

# S3 Bucket untuk Analytics/Reports (Gold Layer)
resource "aws_s3_bucket" "analytics_data" {
  bucket = "${var.project_name}-${var.environment}-analytics-data-${random_id.bucket_suffix.hex}"

  tags = {
    Name        = "${var.project_name}-${var.environment}-analytics-data"
    Application = "DataWarehouse"
    Component   = "DataLake"
    DataLayer   = "Gold"  # Business-ready data
    Environment = var.environment
    Simulation  = "true"
  }
}

# S3 Bucket untuk Athena Query Results
resource "aws_s3_bucket" "athena_results" {
  bucket = "${var.project_name}-${var.environment}-athena-results-${random_id.bucket_suffix.hex}"

  tags = {
    Name        = "${var.project_name}-${var.environment}-athena-results"
    Application = "DataWarehouse"
    Component   = "QueryResults"
    Environment = var.environment
    Simulation  = "true"
  }
}

# ===================================
# S3 BUCKET CONFIGURATIONS
# ===================================

# Versioning untuk data buckets
resource "aws_s3_bucket_versioning" "raw_data" {
  bucket = aws_s3_bucket.raw_data.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_versioning" "processed_data" {
  bucket = aws_s3_bucket.processed_data.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Server-side encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "raw_data" {
  bucket = aws_s3_bucket.raw_data.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "processed_data" {
  bucket = aws_s3_bucket.processed_data.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "analytics_data" {
  bucket = aws_s3_bucket.analytics_data.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Lifecycle policies untuk cost optimization
resource "aws_s3_bucket_lifecycle_configuration" "raw_data" {
  bucket = aws_s3_bucket.raw_data.id

  rule {
    id     = "raw_data_lifecycle"
    status = "Enabled"

    # Apply to all objects
    filter {
      prefix = ""
    }

    # Transition ke IA setelah 30 hari
    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    # Transition ke Glacier setelah 90 hari
    transition {
      days          = 90
      storage_class = "GLACIER"
    }

    # Delete setelah 2 tahun (untuk simulasi)
    expiration {
      days = 730
    }

    # Clean up incomplete multipart uploads
    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "athena_results" {
  bucket = aws_s3_bucket.athena_results.id

  rule {
    id     = "athena_results_cleanup"
    status = "Enabled"

    # Apply to all objects
    filter {
      prefix = ""
    }

    # Delete query results setelah 30 hari
    expiration {
      days = 30
    }
  }
}

# ===================================
# SAMPLE DATA UPLOAD
# ===================================

# Upload sample banking data untuk demo
resource "aws_s3_object" "sample_transactions" {
  bucket = aws_s3_bucket.raw_data.id
  key    = "transactions/year=2024/month=08/transactions.csv"
  content = <<-CSV
transaction_id,account_id,transaction_date,transaction_type,amount,description,merchant_category
T001,ACC001,2024-08-01,debit,50000,ATM Withdrawal,Cash
T002,ACC001,2024-08-01,credit,5000000,Salary Deposit,Salary
T003,ACC002,2024-08-01,debit,25000,Online Purchase,Retail
T004,ACC002,2024-08-01,debit,15000,Food Delivery,Food
T005,ACC003,2024-08-02,credit,100000,Transfer Received,Transfer
T006,ACC003,2024-08-02,debit,75000,Bill Payment,Utilities
T007,ACC001,2024-08-02,debit,200000,Transfer Sent,Transfer
T008,ACC004,2024-08-02,credit,2000000,Investment Return,Investment
T009,ACC004,2024-08-02,debit,500000,Loan Payment,Loan
T010,ACC005,2024-08-03,credit,3000000,Business Revenue,Business
CSV

  content_type = "text/csv"

  tags = {
    Name        = "Sample Transactions Data"
    Application = "DataWarehouse"
    Environment = var.environment
    DataType    = "Transactions"
    Simulation  = "true"
  }
}

# Upload sample customer data
resource "aws_s3_object" "sample_customers" {
  bucket = aws_s3_bucket.raw_data.id
  key    = "customers/customers.csv"
  content = <<-CSV
customer_id,account_id,name,email,phone,city,account_type,account_balance,created_date
C001,ACC001,John Doe,john.doe@email.com,081234567890,Jakarta,Savings,4750000,2023-01-15
C002,ACC002,Jane Smith,jane.smith@email.com,081234567891,Surabaya,Checking,1960000,2023-02-20
C003,ACC003,Bob Johnson,bob.johnson@email.com,081234567892,Bandung,Savings,125000,2023-03-10
C004,ACC004,Alice Brown,alice.brown@email.com,081234567893,Medan,Investment,3500000,2023-04-05
C005,ACC005,Charlie Wilson,charlie.wilson@email.com,081234567894,Semarang,Business,5500000,2023-05-12
CSV

  content_type = "text/csv"

  tags = {
    Name        = "Sample Customer Data"
    Application = "DataWarehouse"
    Environment = var.environment
    DataType    = "Customers"
    Simulation  = "true"
  }
}

# ===================================
# AWS GLUE DATA CATALOG
# ===================================

# Glue Catalog Database
resource "aws_glue_catalog_database" "banking_data" {
  name        = "${var.project_name}_${var.environment}_banking_data"
  description = "Bank XYZ Banking Data Catalog"

  parameters = {
    "classification" = "banking"
    "owner"         = "data-team"
    "environment"   = var.environment
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-banking-data-catalog"
    Application = "DataWarehouse"
    Component   = "DataCatalog"
    Environment = var.environment
    Simulation  = "true"
  }
}

# ===================================
# IAM ROLES untuk Glue
# ===================================

# IAM Role untuk Glue Crawler
resource "aws_iam_role" "glue_crawler_role" {
  name = "${var.project_name}-${var.environment}-glue-crawler-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "glue.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name        = "${var.project_name}-${var.environment}-glue-crawler-role"
    Application = "DataWarehouse"
    Environment = var.environment
    Simulation  = "true"
  }
}

# Attach AWS managed policy untuk Glue
resource "aws_iam_role_policy_attachment" "glue_service_role" {
  role       = aws_iam_role.glue_crawler_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

# Custom policy untuk S3 access
resource "aws_iam_role_policy" "glue_s3_policy" {
  name = "${var.project_name}-${var.environment}-glue-s3-policy"
  role = aws_iam_role.glue_crawler_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.raw_data.arn,
          "${aws_s3_bucket.raw_data.arn}/*",
          aws_s3_bucket.processed_data.arn,
          "${aws_s3_bucket.processed_data.arn}/*"
        ]
      }
    ]
  })
}

# ===================================
# GLUE CRAWLERS
# ===================================

# Glue Crawler untuk transactions data
resource "aws_glue_crawler" "transactions_crawler" {
  database_name = aws_glue_catalog_database.banking_data.name
  name          = "${var.project_name}-${var.environment}-transactions-crawler"
  role          = aws_iam_role.glue_crawler_role.arn

  s3_target {
    path = "s3://${aws_s3_bucket.raw_data.bucket}/transactions/"
  }

  # Schedule crawler untuk run daily (cost optimization: not too frequent)
  schedule = "cron(0 2 * * ? *)"  # Daily at 2 AM

  schema_change_policy {
    update_behavior = "UPDATE_IN_DATABASE"
    delete_behavior = "LOG"
  }

  configuration = jsonencode({
    Version = 1.0
    CrawlerOutput = {
      Partitions = {
        AddOrUpdateBehavior = "InheritFromTable"
      }
      Tables = {
        AddOrUpdateBehavior = "MergeNewColumns"
      }
    }
  })

  tags = {
    Name        = "${var.project_name}-${var.environment}-transactions-crawler"
    Application = "DataWarehouse"
    Component   = "DataCrawler"
    DataType    = "Transactions"
    Environment = var.environment
    Simulation  = "true"
  }
}

# Glue Crawler untuk customers data
resource "aws_glue_crawler" "customers_crawler" {
  database_name = aws_glue_catalog_database.banking_data.name
  name          = "${var.project_name}-${var.environment}-customers-crawler"
  role          = aws_iam_role.glue_crawler_role.arn

  s3_target {
    path = "s3://${aws_s3_bucket.raw_data.bucket}/customers/"
  }

  schedule = "cron(0 3 * * ? *)"  # Daily at 3 AM

  schema_change_policy {
    update_behavior = "UPDATE_IN_DATABASE"
    delete_behavior = "LOG"
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-customers-crawler"
    Application = "DataWarehouse"
    Component   = "DataCrawler"
    DataType    = "Customers"
    Environment = var.environment
    Simulation  = "true"
  }
}

# ===================================
# ATHENA WORKGROUP
# ===================================

# Athena Workgroup untuk query optimization
resource "aws_athena_workgroup" "banking_analytics" {
  name = "${var.project_name}-${var.environment}-banking-analytics"

  configuration {
    # Enforce query result location
    enforce_workgroup_configuration    = true
    publish_cloudwatch_metrics_enabled = true

    result_configuration {
      output_location = "s3://${aws_s3_bucket.athena_results.bucket}/query-results/"

      encryption_configuration {
        encryption_option = "SSE_S3"
      }
    }

    # Bytescanned cutoff untuk cost control
    bytes_scanned_cutoff_per_query = 10737418240  # 10 GB limit
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-banking-analytics"
    Application = "DataWarehouse"
    Component   = "QueryEngine"
    Environment = var.environment
    Simulation  = "true"
    # Cost optimization
    CostControl = "10GB-Query-Limit"
  }
}

# ===================================
# SAMPLE ATHENA QUERIES
# ===================================

# Create sample named queries untuk demo
resource "aws_athena_named_query" "daily_transaction_summary" {
  name        = "${var.project_name}_daily_transaction_summary"
  workgroup   = aws_athena_workgroup.banking_analytics.name
  database    = aws_glue_catalog_database.banking_data.name
  description = "Daily transaction summary report"

  query = <<-SQL
SELECT 
    transaction_date,
    transaction_type,
    COUNT(*) as transaction_count,
    SUM(amount) as total_amount,
    AVG(amount) as avg_amount,
    MIN(amount) as min_amount,
    MAX(amount) as max_amount
FROM transactions
WHERE year = '2024' AND month = '08'
GROUP BY transaction_date, transaction_type
ORDER BY transaction_date, transaction_type;
SQL
}

resource "aws_athena_named_query" "customer_account_analysis" {
  name        = "${var.project_name}_customer_account_analysis"
  workgroup   = aws_athena_workgroup.banking_analytics.name
  database    = aws_glue_catalog_database.banking_data.name
  description = "Customer account balance analysis"

  query = <<-SQL
SELECT 
    c.city,
    c.account_type,
    COUNT(*) as customer_count,
    AVG(c.account_balance) as avg_balance,
    SUM(c.account_balance) as total_balance,
    MIN(c.account_balance) as min_balance,
    MAX(c.account_balance) as max_balance
FROM customers c
GROUP BY c.city, c.account_type
ORDER BY total_balance DESC;
SQL
}

resource "aws_athena_named_query" "transaction_by_merchant_category" {
  name        = "${var.project_name}_transaction_by_category"
  workgroup   = aws_athena_workgroup.banking_analytics.name
  database    = aws_glue_catalog_database.banking_data.name
  description = "Transaction analysis by merchant category"

  query = <<-SQL
SELECT 
    merchant_category,
    COUNT(*) as transaction_count,
    SUM(CASE WHEN transaction_type = 'debit' THEN amount ELSE 0 END) as total_debits,
    SUM(CASE WHEN transaction_type = 'credit' THEN amount ELSE 0 END) as total_credits,
    AVG(amount) as avg_transaction_amount
FROM transactions
WHERE year = '2024' AND month = '08'
    AND transaction_type = 'debit'
GROUP BY merchant_category
ORDER BY total_debits DESC;
SQL
}

# ===================================
# QUICKSIGHT PREPARATION (Optional)
# ===================================

# Create a data source definition untuk QuickSight (commented untuk cost)
# QuickSight memiliki monthly fee, jadi tidak diaktifkan untuk simulasi

# resource "aws_quicksight_data_source" "banking_data" {
#   data_source_id = "${var.project_name}-${var.environment}-banking-data"
#   name           = "Bank XYZ Banking Data"
#   type           = "ATHENA"
#   
#   parameters {
#     athena {
#       work_group = aws_athena_workgroup.banking_analytics.name
#     }
#   }
# }

# ===================================
# CLOUDWATCH MONITORING
# ===================================

# CloudWatch Dashboard untuk monitoring
resource "aws_cloudwatch_dashboard" "data_warehouse" {
  dashboard_name = "${var.project_name}-${var.environment}-data-warehouse"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/S3", "BucketSizeBytes", "BucketName", aws_s3_bucket.raw_data.bucket],
            [".", ".", ".", aws_s3_bucket.processed_data.bucket],
            [".", ".", ".", aws_s3_bucket.analytics_data.bucket]
          ]
          view    = "timeSeries"
          stacked = false
          region  = "ap-southeast-3"
          title   = "S3 Storage Size"
          period  = 3600
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/Glue", "glue.driver.aggregate.numCompletedTasks"],
            [".", "glue.driver.aggregate.numFailedTasks"]
          ]
          view    = "timeSeries"
          stacked = false
          region  = "ap-southeast-3"
          title   = "Glue Job Metrics"
          period  = 3600
        }
      }
    ]
  })
}

# ===================================
# OUTPUTS
# ===================================

output "data_warehouse_info" {
  description = "Informasi Data Warehouse (S3 + Glue + Athena)"
  value = {
    # S3 Buckets
    raw_data_bucket       = aws_s3_bucket.raw_data.bucket
    processed_data_bucket = aws_s3_bucket.processed_data.bucket
    analytics_data_bucket = aws_s3_bucket.analytics_data.bucket
    athena_results_bucket = aws_s3_bucket.athena_results.bucket
    
    # Glue Resources
    glue_database    = aws_glue_catalog_database.banking_data.name
    glue_crawlers    = [
      aws_glue_crawler.transactions_crawler.name,
      aws_glue_crawler.customers_crawler.name
    ]
    
    # Athena Resources
    athena_workgroup = aws_athena_workgroup.banking_analytics.name
    sample_queries   = [
      aws_athena_named_query.daily_transaction_summary.name,
      aws_athena_named_query.customer_account_analysis.name,
      aws_athena_named_query.transaction_by_merchant_category.name
    ]
  }
}

output "redshift_alternative_benefits" {
  description = "Keuntungan menggunakan S3+Glue+Athena vs Redshift"
  value = {
    cost_comparison = {
      redshift_monthly = "$180+ USD (ra3.xlplus single node)"
      s3_glue_athena  = "$5-20 USD (depends on usage)"
      savings         = "90%+ cost reduction"
    }
    architecture_benefits = [
      "Serverless - no cluster management",
      "Pay only for queries run",
      "Automatic scaling",
      "Separation of storage and compute",
      "Integration with AWS analytics services"
    ]
    use_cases = [
      "Ad-hoc analytics queries",
      "Data lake analytics",
      "BI and reporting",
      "Data exploration",
      "Batch analytics workloads"
    ]
    limitations = [
      "Higher latency for complex queries",
      "No real-time querying",
      "Limited concurrent users",
      "No advanced SQL features like Redshift"
    ]
  }
}

output "cost_estimation" {
  description = "Estimasi cost untuk Data Warehouse"
  value = {
    monthly_breakdown = {
      s3_storage_standard = "Free (5GB), then $0.023/GB"
      s3_storage_ia      = "$0.0125/GB (after 30 days)"
      s3_storage_glacier = "$0.004/GB (after 90 days)"
      glue_crawler       = "$0.44/hour (only when running)"
      athena_queries     = "$5.00 per TB scanned"
      cloudwatch         = "Free (basic metrics)"
    }
    estimated_monthly_total = "$5-20 USD (depends on data size and query frequency)"
    free_tier_coverage = "Significant coverage for small datasets"
    scaling_costs = {
      "1TB data"    = "~$23-30/month storage + $5/TB queried"
      "10TB data"   = "~$230-300/month storage + $5/TB queried"
      "100TB data"  = "~$2300-3000/month storage + $5/TB queried"
    }
    cost_optimization_tips = [
      "Use columnar formats (Parquet) to reduce scan costs",
      "Partition data by date/region for faster queries",
      "Use S3 lifecycle policies for older data",
      "Limit query result size and complexity",
      "Use Athena workgroups to control costs"
    ]
  }
}
