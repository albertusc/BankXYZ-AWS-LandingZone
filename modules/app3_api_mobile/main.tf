# ===================================
# App3: Mobile API Module
# Serverless architecture dengan CI/CD pipeline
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

# ===================================
# LAMBDA FUNCTION CREATION
# ===================================

# Create Lambda function code
locals {
  lambda_code = {
    "index.py" = <<-EOF
import json
import boto3
import os
from datetime import datetime
import uuid

# DynamoDB client
dynamodb = boto3.resource('dynamodb')
table_name = os.environ['DYNAMODB_TABLE']
table = dynamodb.Table(table_name)

def lambda_handler(event, context):
    """
    Mobile Banking API Handler
    Handles various mobile banking operations
    """
    
    # CORS headers untuk mobile apps
    headers = {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Headers': 'Content-Type,Authorization',
        'Access-Control-Allow-Methods': 'GET,POST,PUT,DELETE,OPTIONS'
    }
    
    try:
        # Parse request
        http_method = event.get('httpMethod', '')
        path = event.get('path', '')
        body = event.get('body', '{}')
        
        if body:
            body = json.loads(body)
        
        # Handle OPTIONS untuk CORS preflight
        if http_method == 'OPTIONS':
            return {
                'statusCode': 200,
                'headers': headers,
                'body': json.dumps({'message': 'CORS preflight successful'})
            }
        
        # Route berdasarkan path dan method
        if path == '/health' and http_method == 'GET':
            return handle_health_check(headers)
        elif path == '/balance' and http_method == 'GET':
            return handle_balance_check(event, headers)
        elif path == '/transactions' and http_method == 'GET':
            return handle_transaction_history(event, headers)
        elif path == '/transfer' and http_method == 'POST':
            return handle_transfer(body, headers)
        elif path == '/login' and http_method == 'POST':
            return handle_login(body, headers)
        else:
            return {
                'statusCode': 404,
                'headers': headers,
                'body': json.dumps({'error': 'Endpoint not found'})
            }
            
    except Exception as e:
        print(f"Error: {str(e)}")
        return {
            'statusCode': 500,
            'headers': headers,
            'body': json.dumps({'error': 'Internal server error'})
        }

def handle_health_check(headers):
    """Health check endpoint"""
    return {
        'statusCode': 200,
        'headers': headers,
        'body': json.dumps({
            'status': 'healthy',
            'service': 'Bank XYZ Mobile API',
            'version': '1.0.0',
            'timestamp': datetime.now().isoformat(),
            'environment': os.environ.get('ENVIRONMENT', 'prod')
        })
    }

def handle_balance_check(event, headers):
    """Check account balance"""
    # Simulasi balance check
    account_id = event.get('queryStringParameters', {}).get('account_id', 'demo123')
    
    # Simulate balance data
    balance_data = {
        'account_id': account_id,
        'balance': 150000.75,
        'currency': 'IDR',
        'account_type': 'Savings',
        'last_updated': datetime.now().isoformat()
    }
    
    return {
        'statusCode': 200,
        'headers': headers,
        'body': json.dumps(balance_data)
    }

def handle_transaction_history(event, headers):
    """Get transaction history"""
    account_id = event.get('queryStringParameters', {}).get('account_id', 'demo123')
    
    # Simulate transaction history
    transactions = [
        {
            'transaction_id': str(uuid.uuid4()),
            'date': '2024-08-10',
            'type': 'transfer_out',
            'amount': -50000,
            'description': 'Transfer to 1234567890',
            'balance_after': 150000.75
        },
        {
            'transaction_id': str(uuid.uuid4()),
            'date': '2024-08-09',
            'type': 'salary',
            'amount': 5000000,
            'description': 'Salary deposit',
            'balance_after': 200000.75
        },
        {
            'transaction_id': str(uuid.uuid4()),
            'date': '2024-08-08',
            'type': 'transfer_out',
            'amount': -25000,
            'description': 'Online purchase',
            'balance_after': -4999999.25
        }
    ]
    
    return {
        'statusCode': 200,
        'headers': headers,
        'body': json.dumps({
            'account_id': account_id,
            'transactions': transactions
        })
    }

def handle_transfer(body, headers):
    """Handle money transfer"""
    try:
        # Log transaction to DynamoDB
        transaction_id = str(uuid.uuid4())
        transaction_data = {
            'transaction_id': transaction_id,
            'from_account': body.get('from_account'),
            'to_account': body.get('to_account'),
            'amount': body.get('amount'),
            'description': body.get('description', ''),
            'timestamp': datetime.now().isoformat(),
            'status': 'completed'
        }
        
        # Save to DynamoDB
        table.put_item(Item=transaction_data)
        
        return {
            'statusCode': 200,
            'headers': headers,
            'body': json.dumps({
                'transaction_id': transaction_id,
                'status': 'success',
                'message': 'Transfer completed successfully'
            })
        }
        
    except Exception as e:
        return {
            'statusCode': 400,
            'headers': headers,
            'body': json.dumps({'error': f'Transfer failed: {str(e)}'})
        }

def handle_login(body, headers):
    """Handle user login"""
    username = body.get('username')
    password = body.get('password')
    
    # Simulate authentication (tidak real untuk simulasi)
    if username and password:
        # Generate demo JWT token
        token = f"demo_token_{uuid.uuid4().hex[:16]}"
        
        return {
            'statusCode': 200,
            'headers': headers,
            'body': json.dumps({
                'status': 'success',
                'token': token,
                'user_id': f"user_{username}",
                'expires_in': 3600
            })
        }
    else:
        return {
            'statusCode': 401,
            'headers': headers,
            'body': json.dumps({'error': 'Invalid credentials'})
        }
EOF
    
    "requirements.txt" = <<-EOF
boto3>=1.26.0
EOF
  }
}

# Create ZIP file untuk Lambda function
data "archive_file" "lambda_code" {
  type        = "zip"
  output_path = "${path.module}/mobile_api_lambda.zip"
  
  dynamic "source" {
    for_each = local.lambda_code
    content {
      content  = source.value
      filename = source.key
    }
  }
}

# ===================================
# IAM ROLES untuk Lambda
# ===================================

# IAM Role untuk Lambda function
resource "aws_iam_role" "lambda_role" {
  name = "${var.project_name}-${var.environment}-mobile-api-lambda-role"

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

  tags = {
    Name        = "${var.project_name}-${var.environment}-mobile-api-lambda-role"
    Application = "Mobile-API"
    Environment = var.environment
    Simulation  = "true"
  }
}

# IAM Policy untuk Lambda basic execution
resource "aws_iam_role_policy" "lambda_basic" {
  name = "${var.project_name}-${var.environment}-lambda-basic-policy"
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
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

# IAM Policy untuk DynamoDB access
resource "aws_iam_role_policy" "lambda_dynamodb" {
  name = "${var.project_name}-${var.environment}-lambda-dynamodb-policy"
  role = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:UpdateItem",
          "dynamodb:DeleteItem",
          "dynamodb:Query",
          "dynamodb:Scan"
        ]
        Resource = aws_dynamodb_table.transactions.arn
      }
    ]
  })
}

# ===================================
# LAMBDA FUNCTION
# ===================================

# Lambda function untuk Mobile API
resource "aws_lambda_function" "mobile_api" {
  filename      = data.archive_file.lambda_code.output_path
  function_name = "${var.project_name}-${var.environment}-mobile-api"
  role          = aws_iam_role.lambda_role.arn
  handler       = "index.lambda_handler"
  
  source_code_hash = data.archive_file.lambda_code.output_base64sha256
  
  runtime = "python3.9"
  timeout = 30
  
  # Memory configuration - minimal untuk cost
  memory_size = 128  # Free tier: 400,000 GB-seconds per month
  
  # Environment variables
  environment {
    variables = {
      DYNAMODB_TABLE = aws_dynamodb_table.transactions.name
      ENVIRONMENT    = var.environment
    }
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-mobile-api"
    Application = "Mobile-API"
    Component   = "Lambda"
    Environment = var.environment
    Simulation  = "true"
    FreeTier    = "400000-GB-seconds-per-month"
  }

  depends_on = [
    aws_iam_role_policy.lambda_basic,
    aws_iam_role_policy.lambda_dynamodb,
    aws_cloudwatch_log_group.lambda_logs
  ]
}

# CloudWatch Log Group untuk Lambda
resource "aws_cloudwatch_log_group" "lambda_logs" {
  name              = "/aws/lambda/${var.project_name}-${var.environment}-mobile-api"
  retention_in_days = 7  # Minimal retention untuk cost

  tags = {
    Name        = "${var.project_name}-${var.environment}-mobile-api-logs"
    Application = "Mobile-API"
    Environment = var.environment
    Simulation  = "true"
  }
}

# ===================================
# API GATEWAY
# ===================================

# HTTP API Gateway (cheaper than REST API)
resource "aws_apigatewayv2_api" "mobile_api" {
  name          = "${var.project_name}-${var.environment}-mobile-api"
  protocol_type = "HTTP"
  description   = "Bank XYZ Mobile Banking API"

  # CORS configuration
  cors_configuration {
    allow_credentials = false
    allow_headers     = ["content-type", "authorization"]
    allow_methods     = ["GET", "POST", "PUT", "DELETE", "OPTIONS"]
    allow_origins     = ["*"]  # Production: specify exact origins
    expose_headers    = ["date", "keep-alive"]
    max_age          = 86400
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-mobile-api"
    Application = "Mobile-API"
    Component   = "APIGateway"
    Environment = var.environment
    Simulation  = "true"
    APIType     = "HTTP"  # Cheaper than REST
  }
}

# Lambda integration
resource "aws_apigatewayv2_integration" "lambda_integration" {
  api_id = aws_apigatewayv2_api.mobile_api.id

  integration_uri    = aws_lambda_function.mobile_api.invoke_arn
  integration_type   = "AWS_PROXY"
  integration_method = "POST"
}

# API Gateway routes
resource "aws_apigatewayv2_route" "health" {
  api_id    = aws_apigatewayv2_api.mobile_api.id
  route_key = "GET /health"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

resource "aws_apigatewayv2_route" "balance" {
  api_id    = aws_apigatewayv2_api.mobile_api.id
  route_key = "GET /balance"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

resource "aws_apigatewayv2_route" "transactions" {
  api_id    = aws_apigatewayv2_api.mobile_api.id
  route_key = "GET /transactions"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

resource "aws_apigatewayv2_route" "transfer" {
  api_id    = aws_apigatewayv2_api.mobile_api.id
  route_key = "POST /transfer"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

resource "aws_apigatewayv2_route" "login" {
  api_id    = aws_apigatewayv2_api.mobile_api.id
  route_key = "POST /login"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

# Default stage untuk API Gateway
resource "aws_apigatewayv2_stage" "default" {
  api_id = aws_apigatewayv2_api.mobile_api.id

  name        = "$default"
  auto_deploy = true

  # Access logging configuration
  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.api_gateway_logs.arn
    format = jsonencode({
      requestId      = "$context.requestId"
      ip             = "$context.identity.sourceIp"
      requestTime    = "$context.requestTime"
      httpMethod     = "$context.httpMethod"
      routeKey       = "$context.routeKey"
      status         = "$context.status"
      protocol       = "$context.protocol"
      responseLength = "$context.responseLength"
    })
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-mobile-api-stage"
    Application = "Mobile-API"
    Environment = var.environment
    Simulation  = "true"
  }
}

# CloudWatch Log Group untuk API Gateway
resource "aws_cloudwatch_log_group" "api_gateway_logs" {
  name              = "/aws/apigateway/${var.project_name}-${var.environment}-mobile-api"
  retention_in_days = 7

  tags = {
    Name        = "${var.project_name}-${var.environment}-api-gateway-logs"
    Application = "Mobile-API"
    Environment = var.environment
    Simulation  = "true"
  }
}

# Lambda permission untuk API Gateway
resource "aws_lambda_permission" "api_gateway" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.mobile_api.function_name
  principal     = "apigateway.amazonaws.com"

  source_arn = "${aws_apigatewayv2_api.mobile_api.execution_arn}/*/*"
}

# ===================================
# DYNAMODB TABLE
# ===================================

# DynamoDB table untuk transaction logs
resource "aws_dynamodb_table" "transactions" {
  name           = "${var.project_name}-${var.environment}-transactions"
  billing_mode   = "PAY_PER_REQUEST"  # Serverless pricing
  hash_key       = "transaction_id"

  attribute {
    name = "transaction_id"
    type = "S"
  }

  # Global Secondary Index untuk query by account
  attribute {
    name = "from_account"
    type = "S"
  }

  global_secondary_index {
    name               = "AccountIndex"
    hash_key           = "from_account"
    projection_type    = "ALL"
  }

  # TTL untuk automatic cleanup (cost optimization)
  ttl {
    attribute_name = "ttl"
    enabled        = true
  }

  # Point-in-time recovery (additional cost - disabled untuk simulasi)
  point_in_time_recovery {
    enabled = false
  }

  # Server-side encryption
  server_side_encryption {
    enabled = true
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-transactions"
    Application = "Mobile-API"
    Component   = "Database"
    Environment = var.environment
    Simulation  = "true"
    BillingMode = "PayPerRequest"
    FreeTier    = "25GB-storage-2.5M-reads-writes"
  }
}

# ===================================
# CI/CD PIPELINE
# ===================================

# CodeCommit repository
resource "aws_codecommit_repository" "mobile_api" {
  repository_name = "${var.project_name}-${var.environment}-mobile-api"
  description     = "Repository untuk Mobile Banking API"

  tags = {
    Name        = "${var.project_name}-${var.environment}-mobile-api-repo"
    Application = "Mobile-API"
    Component   = "SourceControl"
    Environment = var.environment
    Simulation  = "true"
  }
}

# S3 bucket untuk CodeBuild artifacts
resource "aws_s3_bucket" "codebuild_artifacts" {
  bucket = "${var.project_name}-${var.environment}-mobile-api-artifacts-${random_id.bucket_suffix.hex}"

  tags = {
    Name        = "${var.project_name}-${var.environment}-codebuild-artifacts"
    Application = "Mobile-API"
    Component   = "Artifacts"
    Environment = var.environment
    Simulation  = "true"
  }
}

resource "random_id" "bucket_suffix" {
  byte_length = 4
}

# S3 bucket versioning
resource "aws_s3_bucket_versioning" "codebuild_artifacts" {
  bucket = aws_s3_bucket.codebuild_artifacts.id
  versioning_configuration {
    status = "Enabled"
  }
}

# S3 bucket server-side encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "codebuild_artifacts" {
  bucket = aws_s3_bucket.codebuild_artifacts.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# IAM Role untuk CodeBuild
resource "aws_iam_role" "codebuild_role" {
  name = "${var.project_name}-${var.environment}-mobile-api-codebuild-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "codebuild.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name        = "${var.project_name}-${var.environment}-codebuild-role"
    Application = "Mobile-API"
    Environment = var.environment
    Simulation  = "true"
  }
}

# IAM Policy untuk CodeBuild
resource "aws_iam_role_policy" "codebuild_policy" {
  role = aws_iam_role.codebuild_role.name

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
        Resource = "arn:aws:logs:*:*:*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:GetObjectVersion",
          "s3:PutObject"
        ]
        Resource = "${aws_s3_bucket.codebuild_artifacts.arn}/*"
      },
      {
        Effect = "Allow"
        Action = [
          "lambda:UpdateFunctionCode",
          "lambda:GetFunction"
        ]
        Resource = aws_lambda_function.mobile_api.arn
      }
    ]
  })
}

# CodeBuild project
resource "aws_codebuild_project" "mobile_api" {
  name          = "${var.project_name}-${var.environment}-mobile-api-build"
  description   = "Build project untuk Mobile Banking API"
  service_role  = aws_iam_role.codebuild_role.arn

  artifacts {
    type = "S3"
    location = aws_s3_bucket.codebuild_artifacts.bucket
  }

  environment {
    compute_type                = "BUILD_GENERAL1_SMALL"  # Smallest untuk cost
    image                      = "aws/codebuild/amazonlinux2-x86_64-standard:3.0"
    type                       = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"

    environment_variable {
      name  = "LAMBDA_FUNCTION_NAME"
      value = aws_lambda_function.mobile_api.function_name
    }
  }

  source {
    type = "CODECOMMIT"
    location = aws_codecommit_repository.mobile_api.clone_url_http
    
    buildspec = "buildspec.yml"
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-mobile-api-build"
    Application = "Mobile-API"
    Component   = "Build"
    Environment = var.environment
    Simulation  = "true"
  }
}

# IAM Role untuk CodePipeline
resource "aws_iam_role" "codepipeline_role" {
  name = "${var.project_name}-${var.environment}-mobile-api-pipeline-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "codepipeline.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name        = "${var.project_name}-${var.environment}-pipeline-role"
    Application = "Mobile-API"
    Environment = var.environment
    Simulation  = "true"
  }
}

# IAM Policy untuk CodePipeline
resource "aws_iam_role_policy" "codepipeline_policy" {
  role = aws_iam_role.codepipeline_role.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetBucketVersioning",
          "s3:GetObject",
          "s3:GetObjectVersion",
          "s3:PutObject"
        ]
        Resource = [
          aws_s3_bucket.codebuild_artifacts.arn,
          "${aws_s3_bucket.codebuild_artifacts.arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "codecommit:CancelUploadArchive",
          "codecommit:GetBranch",
          "codecommit:GetCommit",
          "codecommit:GetRepository",
          "codecommit:ListBranches",
          "codecommit:ListRepositories"
        ]
        Resource = aws_codecommit_repository.mobile_api.arn
      },
      {
        Effect = "Allow"
        Action = [
          "codebuild:BatchGetBuilds",
          "codebuild:StartBuild"
        ]
        Resource = aws_codebuild_project.mobile_api.arn
      }
    ]
  })
}

# CodePipeline
resource "aws_codepipeline" "mobile_api" {
  name     = "${var.project_name}-${var.environment}-mobile-api-pipeline"
  role_arn = aws_iam_role.codepipeline_role.arn

  artifact_store {
    location = aws_s3_bucket.codebuild_artifacts.bucket
    type     = "S3"
  }

  stage {
    name = "Source"

    action {
      name             = "Source"
      category         = "Source"
      owner            = "AWS"
      provider         = "CodeCommit"
      version          = "1"
      output_artifacts = ["source_output"]

      configuration = {
        RepositoryName = aws_codecommit_repository.mobile_api.repository_name
        BranchName     = "main"
      }
    }
  }

  stage {
    name = "Build"

    action {
      name             = "Build"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      input_artifacts  = ["source_output"]
      output_artifacts = ["build_output"]
      version          = "1"

      configuration = {
        ProjectName = aws_codebuild_project.mobile_api.name
      }
    }
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-mobile-api-pipeline"
    Application = "Mobile-API"
    Component   = "Pipeline"
    Environment = var.environment
    Simulation  = "true"
  }
}

# ===================================
# OUTPUTS
# ===================================

output "mobile_api_info" {
  description = "Informasi Mobile Banking API"
  value = {
    api_gateway_url = aws_apigatewayv2_api.mobile_api.api_endpoint
    lambda_function = aws_lambda_function.mobile_api.function_name
    dynamodb_table  = aws_dynamodb_table.transactions.name
    # API endpoints
    endpoints = {
      health       = "${aws_apigatewayv2_api.mobile_api.api_endpoint}/health"
      balance      = "${aws_apigatewayv2_api.mobile_api.api_endpoint}/balance?account_id=demo123"
      transactions = "${aws_apigatewayv2_api.mobile_api.api_endpoint}/transactions?account_id=demo123"
      transfer     = "${aws_apigatewayv2_api.mobile_api.api_endpoint}/transfer (POST)"
      login        = "${aws_apigatewayv2_api.mobile_api.api_endpoint}/login (POST)"
    }
  }
}

output "cicd_info" {
  description = "Informasi CI/CD Pipeline"
  value = {
    codecommit_repo    = aws_codecommit_repository.mobile_api.repository_name
    codecommit_url     = aws_codecommit_repository.mobile_api.clone_url_http
    codebuild_project  = aws_codebuild_project.mobile_api.name
    codepipeline_name  = aws_codepipeline.mobile_api.name
    artifacts_bucket   = aws_s3_bucket.codebuild_artifacts.bucket
  }
}

output "cost_estimation" {
  description = "Estimasi cost untuk Mobile API"
  value = {
    monthly_breakdown = {
      lambda_requests     = "Free (1M requests)"
      lambda_compute      = "Free (400,000 GB-seconds)"
      api_gateway_requests = "Free (1M requests)"
      dynamodb_storage    = "Free (25GB)"
      dynamodb_operations = "Free (2.5M read/write)"
      s3_storage         = "Free (5GB)"
      codecommit_storage = "Free (5 users, 50GB)"
      codebuild_minutes  = "Free (100 build minutes)"
    }
    total_monthly_estimate = "$0 USD (100% Free Tier eligible)"
    production_scaling = {
      additional_lambda_requests = "$0.20 per 1M requests"
      additional_api_requests    = "$1.00 per 1M requests"  
      additional_dynamodb_read   = "$0.25 per 1M read units"
      additional_dynamodb_write  = "$1.25 per 1M write units"
      additional_s3_storage      = "$0.023 per GB"
    }
    serverless_benefits = [
      "Pay only for actual usage",
      "Automatic scaling",
      "No server management",
      "High availability built-in",
      "Cost-effective for variable workloads"
    ]
  }
}
