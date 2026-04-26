# ===================================
# App1: Internet Banking Module
# High-scale web application dengan database
# ===================================

# Variables
variable "vpc_id" {
  description = "VPC ID untuk deployment"
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs untuk Load Balancer"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "Private subnet IDs untuk aplikasi"
  type        = list(string)
}

variable "db_subnet_group_name" {
  description = "DB subnet group name untuk RDS"
  type        = string
}

variable "project_name" {
  description = "Nama project"
  type        = string
}

variable "environment" {
  description = "Environment (prod)"
  type        = string
  default     = "prod"
}

variable "database_password" {
  description = "Database password for the Internet Banking RDS instance"
  type        = string
  sensitive   = true
}

# Data sources
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# ===================================
# SECURITY GROUPS
# ===================================

# Security Group untuk Application Load Balancer
resource "aws_security_group" "alb" {
  name_prefix = "${var.project_name}-${var.environment}-alb-"
  vpc_id      = var.vpc_id

  description = "Security group untuk Internet Banking ALB"

  # HTTP dari internet
  ingress {
    description = "HTTP dari Internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTPS dari internet
  ingress {
    description = "HTTPS dari Internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # All outbound
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-alb-sg"
    Application = "InternetBanking"
    Component   = "LoadBalancer"
    Environment = var.environment
    Simulation  = "true"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Security Group untuk Web Application Servers
resource "aws_security_group" "web_app" {
  name_prefix = "${var.project_name}-${var.environment}-web-"
  vpc_id      = var.vpc_id

  description = "Security group untuk Internet Banking web servers"

  # HTTP dari ALB
  ingress {
    description     = "HTTP dari ALB"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  # SSH untuk admin (dari bastion - untuk simulasi dari VPC)
  ingress {
    description = "SSH dari VPC"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.selected.cidr_block]
  }

  # All outbound
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-web-sg"
    Application = "InternetBanking"
    Component   = "WebServer"
    Environment = var.environment
    Simulation  = "true"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Security Group untuk Database
resource "aws_security_group" "database" {
  name_prefix = "${var.project_name}-${var.environment}-db-"
  vpc_id      = var.vpc_id

  description = "Security group untuk PostgreSQL database"

  # PostgreSQL dari web servers
  ingress {
    description     = "PostgreSQL dari Web Servers"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.web_app.id]
  }

  # No outbound rules (default allow all) - database hanya respond

  tags = {
    Name        = "${var.project_name}-${var.environment}-db-sg"
    Application = "InternetBanking"
    Component   = "Database"
    Environment = var.environment
    Simulation  = "true"
    Security    = "Database-Only-Access"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Data source untuk VPC info
data "aws_vpc" "selected" {
  id = var.vpc_id
}

# ===================================
# APPLICATION LOAD BALANCER
# ===================================

# Application Load Balancer untuk high availability
# Free tier: 750 hours per month, 15 GB data processing
resource "aws_lb" "internet_banking" {
  name               = "${var.project_name}-${var.environment}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = var.public_subnet_ids

  # Disable deletion protection untuk simulasi
  enable_deletion_protection = false

  # Cost optimization: disable access logs untuk simulasi
  # Production: enable untuk compliance
  # access_logs {
  #   bucket  = aws_s3_bucket.lb_logs.bucket
  #   prefix  = "internetbanking-alb"
  #   enabled = true
  # }

  tags = {
    Name        = "${var.project_name}-${var.environment}-alb"
    Application = "InternetBanking"
    Component   = "LoadBalancer"
    Environment = var.environment
    Simulation  = "true"
    # Cost monitoring
    FreeTierEligible = "750-hours-per-month"
  }
}

# Target Group untuk ALB
resource "aws_lb_target_group" "web_app" {
  name     = "${var.project_name}-${var.environment}-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  # Health check configuration
  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    matcher             = "200"
    path                = "/health"
    port                = "traffic-port"
    protocol            = "HTTP"
    timeout             = 5
    unhealthy_threshold = 2
  }

  # Deregistration delay - faster untuk simulasi
  deregistration_delay = 30  # Default: 300

  tags = {
    Name        = "${var.project_name}-${var.environment}-tg"
    Application = "InternetBanking"
    Component   = "TargetGroup"
    Environment = var.environment
    Simulation  = "true"
  }
}

# ALB Listener
resource "aws_lb_listener" "web_app" {
  load_balancer_arn = aws_lb.internet_banking.arn
  port              = "80"
  protocol          = "HTTP"

  # Default action
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web_app.arn
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-listener"
    Application = "InternetBanking"
    Environment = var.environment
    Simulation  = "true"
  }
}

# ===================================
# LAUNCH TEMPLATE & AUTO SCALING
# ===================================

# User data script untuk install web server
locals {
  user_data = base64encode(<<-EOF
    #!/bin/bash
    yum update -y
    yum install -y httpd
    systemctl start httpd
    systemctl enable httpd
    
    # Simple Internet Banking landing page
    cat > /var/www/html/index.html << 'HTML'
    ${templatefile("${path.module}/templates/index.html.tftpl", {
      environment = var.environment
    })}
  HTML
    
    # Health check endpoint
    cat > /var/www/html/health << 'HEALTH'
    OK
HEALTH
    
    # Install CloudWatch agent untuk monitoring
    yum install -y amazon-cloudwatch-agent
    
    # Log untuk troubleshooting
    echo "Internet Banking server setup completed at $(date)" >> /var/log/setup.log
    EOF
  )
}

# Launch Template untuk Auto Scaling
resource "aws_launch_template" "web_app" {
  name_prefix   = "${var.project_name}-${var.environment}-lt-"
  description   = "Launch template untuk Internet Banking servers"
  image_id      = data.aws_ami.amazon_linux.id
  instance_type = "t3.micro"  # Jakarta region compatible

  vpc_security_group_ids = [aws_security_group.web_app.id]

  # User data untuk setup web server
  user_data = local.user_data

  # Instance metadata options untuk security
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"  # IMDSv2 only
  }

  # Monitoring
  monitoring {
    enabled = true
  }

  # Instance profile untuk CloudWatch (would need IAM role in production)
  # iam_instance_profile {
  #   name = aws_iam_instance_profile.web_app.name
  # }

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = "${var.project_name}-${var.environment}-web-server"
      Application = "InternetBanking"
      Component   = "WebServer"
      Environment = var.environment
      Simulation  = "true"
      FreeTier    = "t2.micro"
    }
  }

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-launch-template"
    Application = "InternetBanking"
    Environment = var.environment
    Simulation  = "true"
  }
}

# Auto Scaling Group - minimal untuk cost control
resource "aws_autoscaling_group" "web_app" {
  name                = "${var.project_name}-${var.environment}-asg"
  vpc_zone_identifier = var.private_subnet_ids
  target_group_arns   = [aws_lb_target_group.web_app.arn]
  
  # Minimal scaling untuk simulasi
  min_size         = 1  # Minimal cost
  max_size         = 1  # Prevent cost overrun
  desired_capacity = 1  # Single instance

  # Health check
  health_check_type         = "ELB"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.web_app.id
    version = "$Latest"
  }

  # Instance refresh untuk updates
  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 0  # Allow full replacement untuk simulasi
    }
  }

  tag {
    key                 = "Name"
    value               = "${var.project_name}-${var.environment}-asg"
    propagate_at_launch = false
  }

  tag {
    key                 = "Application"
    value               = "InternetBanking"
    propagate_at_launch = true
  }

  tag {
    key                 = "Environment"
    value               = var.environment
    propagate_at_launch = true
  }

  tag {
    key                 = "Simulation"
    value               = "true"
    propagate_at_launch = true
  }

  tag {
    key                 = "CostOptimization"
    value               = "SingleInstance"
    propagate_at_launch = true
  }
}

# ===================================
# RDS POSTGRESQL DATABASE
# ===================================

# DB Parameter Group untuk optimization
resource "aws_db_parameter_group" "postgres" {
  family = "postgres14"
  name   = "${var.project_name}-${var.environment}-postgres-params"

  # Basic optimization untuk simulasi
  parameter {
    name  = "shared_preload_libraries"
    value = "pg_stat_statements"
  }

  parameter {
    name  = "log_statement"
    value = "all"
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-db-params"
    Application = "InternetBanking"
    Environment = var.environment
    Simulation  = "true"
  }
}

# RDS PostgreSQL Instance
resource "aws_db_instance" "postgres" {
  identifier = "${var.project_name}-${var.environment}-postgres"

  # Engine configuration
  engine         = "postgres"
  engine_version = "14"  # Latest stable available in Jakarta region
  instance_class = "db.t3.micro"  # Jakarta region compatible

  # Storage configuration - optimized untuk cost
  allocated_storage     = 20    # Free tier: 20GB
  max_allocated_storage = 25    # Minimal auto-scaling
  storage_type          = "gp2" # General purpose SSD
  storage_encrypted     = true  # Security best practice

  # Database configuration
  db_name  = "internetbanking"
  username = "dbadmin"
  password = var.database_password

  # Network & Security
  db_subnet_group_name   = var.db_subnet_group_name
  vpc_security_group_ids = [aws_security_group.database.id]
  publicly_accessible    = false  # Security: private only

  # Backup & Maintenance - optimized untuk cost
  backup_retention_period = 1     # Minimal untuk simulasi
  backup_window          = "03:00-04:00"  # Low traffic time
  maintenance_window     = "sun:04:00-sun:05:00"

  # High Availability - disabled untuk cost
  multi_az = false  # Single AZ untuk simulasi

  # Monitoring - basic untuk cost control
  monitoring_interval = 0  # Disable enhanced monitoring
  # monitoring_role_arn = aws_iam_role.rds_enhanced_monitoring.arn

  # Performance Insights - disabled untuk cost
  performance_insights_enabled = false

  # Parameter group
  parameter_group_name = aws_db_parameter_group.postgres.name

  # Deletion protection - disabled untuk simulasi
  deletion_protection = false
  skip_final_snapshot = true  # Skip untuk simulasi

  tags = {
    Name        = "${var.project_name}-${var.environment}-postgres"
    Application = "InternetBanking"
    Component   = "Database"
    Environment = var.environment
    Simulation  = "true"
    Engine      = "PostgreSQL"
    FreeTier    = "db.t3.micro-20GB"
    # Cost optimization notes
    CostOptimization = "SingleAZ-MinimalBackup-NoEnhancedMonitoring"
  }
}

# ===================================
# OUTPUTS
# ===================================

output "load_balancer_info" {
  description = "Informasi Application Load Balancer"
  value = {
    dns_name    = aws_lb.internet_banking.dns_name
    zone_id     = aws_lb.internet_banking.zone_id
    arn         = aws_lb.internet_banking.arn
    url         = "http://${aws_lb.internet_banking.dns_name}"
  }
}

output "database_info" {
  description = "Informasi RDS PostgreSQL"
  value = {
    endpoint = aws_db_instance.postgres.endpoint
    port     = aws_db_instance.postgres.port
    database = aws_db_instance.postgres.db_name
    username = aws_db_instance.postgres.username
    # Note: password tidak di-output untuk security
  }
  sensitive = true
}

output "autoscaling_info" {
  description = "Informasi Auto Scaling Group"
  value = {
    asg_name     = aws_autoscaling_group.web_app.name
    asg_arn      = aws_autoscaling_group.web_app.arn
    min_size     = aws_autoscaling_group.web_app.min_size
    max_size     = aws_autoscaling_group.web_app.max_size
    desired_size = aws_autoscaling_group.web_app.desired_capacity
  }
}

output "cost_estimation" {
  description = "Estimasi cost untuk Internet Banking"
  value = {
    monthly_breakdown = {
      ec2_instances      = "Free (t2.micro 750h)"
      rds_database       = "Jakarta compatible (db.t3.micro 750h)"
      load_balancer      = "Free (750h + 15GB processing)"
      data_transfer      = "~$5-10 USD"
      ebs_storage        = "Free (30GB)"
    }
    total_monthly_estimate = "~$5-10 USD (mostly data transfer)"
    free_tier_coverage     = "95% covered by Free Tier"
    production_scaling = {
      multi_az_rds       = "+$15-20/month"
      enhanced_monitoring = "+$1-2/month"
      additional_instances = "+$8.5/instance/month"
    }
  }
}
