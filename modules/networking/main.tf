# ===================================
# Networking Module - Hub and Spoke Simulation
# Bank XYZ Landing Zone
# ===================================

# Variables untuk networking module
variable "vpc_cidr" {
  description = "CIDR block untuk VPC Hub"
  type        = string
  default     = "10.0.0.0/16"
}

variable "project_name" {
  description = "Nama project untuk naming"
  type        = string
}

variable "environment" {
  description = "Environment (akan selalu 'hub' untuk VPC ini)"
  type        = string
  default     = "hub"
}

# Data sources
# Jakarta region has 3 AZs: ap-southeast-3a, ap-southeast-3b, ap-southeast-3c
locals {
  # Using static AZ list for Jakarta region to avoid count dependency issues
  availability_zones = ["ap-southeast-3a", "ap-southeast-3b", "ap-southeast-3c"]
  az_count = min(2, length(local.availability_zones))
}

# ===================================
# VPC HUB (Akun App1-Prod)
# ===================================

# VPC utama yang akan berfungsi sebagai "Hub" dalam arsitektur Hub-and-Spoke
# Dalam implementasi real, VPC ini akan terhubung dengan Transit Gateway
# Untuk simulasi, kita hanya buat VPC dengan konektivitas terbatas
resource "aws_vpc" "hub" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true
  
  # Enable VPC Flow Logs untuk monitoring (free tier eligible)
  tags = {
    Name                = "${var.project_name}-${var.environment}-vpc"
    Type                = "Hub-VPC"
    Purpose             = "Central-Connectivity"
    Environment         = var.environment
    # Tag untuk cost allocation
    NetworkTier         = "Hub"
    # Simulation identifier
    Simulation          = "true"
    # Production readiness indicator
    ProductionReady     = "false"  # Ini simulasi
  }
}

# Internet Gateway untuk akses internet
# Diperlukan untuk NAT Gateway dan public subnets
resource "aws_internet_gateway" "hub" {
  vpc_id = aws_vpc.hub.id

  tags = {
    Name        = "${var.project_name}-${var.environment}-igw"
    Purpose     = "Internet-Access"
    Environment = var.environment
    Simulation  = "true"
  }
}

# ===================================
# SUBNETS CONFIGURATION
# ===================================

# Public Subnets - untuk NAT Gateway dan Load Balancers
# Minimal 2 AZ untuk high availability (required oleh ALB)
resource "aws_subnet" "public" {
  count = local.az_count
  
  vpc_id                  = aws_vpc.hub.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, count.index)
  availability_zone       = local.availability_zones[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name        = "${var.project_name}-${var.environment}-public-${count.index + 1}"
    Type        = "Public"
    Tier        = "Web"
    Environment = var.environment
    AZ          = local.availability_zones[count.index]
    Simulation  = "true"
    # Tag untuk ELB discovery
    "kubernetes.io/role/elb" = "1"
  }
}

# Private Subnets - untuk aplikasi dan database
# Menggunakan 2 AZ untuk basic redundancy
resource "aws_subnet" "private_app" {
  count = local.az_count
  
  vpc_id            = aws_vpc.hub.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index + 10)
  availability_zone = local.availability_zones[count.index]

  tags = {
    Name        = "${var.project_name}-${var.environment}-private-app-${count.index + 1}"
    Type        = "Private"
    Tier        = "Application"
    Environment = var.environment
    AZ          = local.availability_zones[count.index]
    Simulation  = "true"
    # Tag untuk internal load balancer
    "kubernetes.io/role/internal-elb" = "1"
  }
}

# Database Subnets - isolated untuk security
resource "aws_subnet" "private_db" {
  count = local.az_count
  
  vpc_id            = aws_vpc.hub.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index + 20)
  availability_zone = local.availability_zones[count.index]

  tags = {
    Name        = "${var.project_name}-${var.environment}-private-db-${count.index + 1}"
    Type        = "Private"
    Tier        = "Database"
    Environment = var.environment
    AZ          = local.availability_zones[count.index]
    Simulation  = "true"
    # Security classification
    DataClassification = "Sensitive"
  }
}

# DB Subnet Group untuk RDS
resource "aws_db_subnet_group" "main" {
  name       = "${var.project_name}-${var.environment}-db-subnet-group"
  subnet_ids = aws_subnet.private_db[*].id

  tags = {
    Name        = "${var.project_name}-${var.environment}-db-subnet-group"
    Purpose     = "RDS-Database"
    Environment = var.environment
    Simulation  = "true"
  }
}

# ===================================
# NAT GATEWAY (Cost Optimized)
# ===================================

# Elastic IP untuk NAT Gateway
# Hanya 1 NAT Gateway untuk cost optimization (production: 1 per AZ)
resource "aws_eip" "nat" {
  domain = "vpc"
  
  # Depend on IGW
  depends_on = [aws_internet_gateway.hub]

  tags = {
    Name        = "${var.project_name}-${var.environment}-nat-eip"
    Purpose     = "NAT-Gateway"
    Environment = var.environment
    Simulation  = "true"
    # Cost optimization note
    CostOptimization = "Single-NAT-Gateway-For-Cost-Savings"
  }
}

# NAT Gateway - hanya 1 untuk simulasi (cost: ~$45/month)
# Production: biasanya 1 per AZ untuk high availability
resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = {
    Name        = "${var.project_name}-${var.environment}-nat-gw"
    Purpose     = "Private-Internet-Access"
    Environment = var.environment
    Simulation  = "true"
    # Cost monitoring
    EstimatedMonthlyCost = "~$45 USD"
    CostOptimization     = "Single-NAT-For-All-Private-Subnets"
  }

  depends_on = [aws_internet_gateway.hub]
}

# ===================================
# ROUTE TABLES
# ===================================

# Route Table untuk Public Subnets
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.hub.id

  # Default route ke Internet Gateway
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.hub.id
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-public-rt"
    Type        = "Public"
    Environment = var.environment
    Simulation  = "true"
  }
}

# Route Table untuk Private App Subnets
resource "aws_route_table" "private_app" {
  vpc_id = aws_vpc.hub.id

  # Route ke NAT Gateway untuk internet access
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.main.id
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-private-app-rt"
    Type        = "Private-App"
    Environment = var.environment
    Simulation  = "true"
  }
}

# Route Table untuk Database Subnets (no internet access)
resource "aws_route_table" "private_db" {
  vpc_id = aws_vpc.hub.id

  # No default route - database hanya dapat diakses internal
  # Ini adalah best practice untuk security

  tags = {
    Name        = "${var.project_name}-${var.environment}-private-db-rt"
    Type        = "Private-DB"
    Environment = var.environment
    Simulation  = "true"
    Security    = "No-Internet-Access"
  }
}

# Route Table Associations
resource "aws_route_table_association" "public" {
  count = length(aws_subnet.public)
  
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "private_app" {
  count = length(aws_subnet.private_app)
  
  subnet_id      = aws_subnet.private_app[count.index].id
  route_table_id = aws_route_table.private_app.id
}

resource "aws_route_table_association" "private_db" {
  count = length(aws_subnet.private_db)
  
  subnet_id      = aws_subnet.private_db[count.index].id
  route_table_id = aws_route_table.private_db.id
}

# ===================================
# SIMULASI DIRECT CONNECT
# ===================================

# Customer Gateway untuk simulasi koneksi on-premise
# Dalam production, ini akan replace dengan Direct Connect
# Direct Connect cost: $0.30/hour (~$216/month) - too expensive untuk simulasi
resource "aws_customer_gateway" "onpremise_simulation" {
  bgp_asn    = 65000  # Private ASN
  ip_address = "203.0.113.12"  # Dummy public IP untuk simulasi
  type       = "ipsec.1"

  tags = {
    Name        = "${var.project_name}-${var.environment}-customer-gw"
    Purpose     = "OnPremise-Simulation"
    Environment = var.environment
    Simulation  = "true"
    # Cost optimization note
    CostNote    = "VPN-Instead-Of-DirectConnect-For-Cost-Savings"
    RealWorld   = "Production-Should-Use-DirectConnect"
  }
}

# Virtual Private Gateway
resource "aws_vpn_gateway" "main" {
  vpc_id = aws_vpc.hub.id

  tags = {
    Name        = "${var.project_name}-${var.environment}-vpn-gw"
    Purpose     = "OnPremise-Connectivity"
    Environment = var.environment
    Simulation  = "true"
  }
}

# VPN Connection sebagai pengganti Direct Connect
# Cost: ~$0.05/hour (~$36/month) - much cheaper than Direct Connect
resource "aws_vpn_connection" "onpremise" {
  customer_gateway_id = aws_customer_gateway.onpremise_simulation.id
  vpn_gateway_id      = aws_vpn_gateway.main.id
  type                = "ipsec.1"
  static_routes_only  = true

  tags = {
    Name        = "${var.project_name}-${var.environment}-vpn-connection"
    Purpose     = "DirectConnect-Simulation"
    Environment = var.environment
    Simulation  = "true"
    # Documentation untuk production
    ProductionNote = "Replace-With-DirectConnect-For-Production"
    CostComparison = "VPN-$36-vs-DirectConnect-$216-per-month"
  }
}

# VPN Connection Route untuk on-premise CIDR
resource "aws_vpn_connection_route" "onpremise" {
  vpn_connection_id      = aws_vpn_connection.onpremise.id
  destination_cidr_block = "192.168.0.0/16"  # Simulasi on-premise network
}

# Route propagation ke private route table
resource "aws_vpn_gateway_route_propagation" "private_app" {
  vpn_gateway_id = aws_vpn_gateway.main.id
  route_table_id = aws_route_table.private_app.id
}

# ===================================
# NETWORK ACLs (Basic Security)
# ===================================

# Network ACL untuk Database subnets - extra security layer
resource "aws_network_acl" "database" {
  vpc_id     = aws_vpc.hub.id
  subnet_ids = aws_subnet.private_db[*].id

  # Allow inbound dari application subnets only
  ingress {
    protocol   = "tcp"
    rule_no    = 100
    action     = "allow"
    cidr_block = aws_subnet.private_app[0].cidr_block
    from_port  = 5432  # PostgreSQL
    to_port    = 5432
  }

  ingress {
    protocol   = "tcp" 
    rule_no    = 110
    action     = "allow"
    cidr_block = aws_subnet.private_app[1].cidr_block
    from_port  = 5432  # PostgreSQL
    to_port    = 5432
  }

  # Allow outbound responses
  egress {
    protocol   = "tcp"
    rule_no    = 100
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-db-nacl"
    Purpose     = "Database-Security"
    Environment = var.environment
    Simulation  = "true"
    Security    = "Restrict-DB-Access"
  }
}

# ===================================
# OUTPUTS
# ===================================

output "vpc_info" {
  description = "Informasi VPC Hub"
  value = {
    vpc_id              = aws_vpc.hub.id
    vpc_cidr            = aws_vpc.hub.cidr_block
    internet_gateway_id = aws_internet_gateway.hub.id
    nat_gateway_id      = aws_nat_gateway.main.id
  }
}

output "subnet_info" {
  description = "Informasi Subnets"
  value = {
    public_subnet_ids     = aws_subnet.public[*].id
    private_app_subnet_ids = aws_subnet.private_app[*].id
    private_db_subnet_ids  = aws_subnet.private_db[*].id
    db_subnet_group_name   = aws_db_subnet_group.main.name
  }
}

output "connectivity_info" {
  description = "Informasi konektivitas on-premise"
  value = {
    vpn_connection_id = aws_vpn_connection.onpremise.id
    vpn_gateway_id    = aws_vpn_gateway.main.id
    customer_gateway_id = aws_customer_gateway.onpremise_simulation.id
    # Documentation
    production_notes = {
      direct_connect_alternative = "Use AWS Direct Connect untuk production"
      cost_comparison = "VPN $36/month vs Direct Connect $216/month"
      latency_consideration = "Direct Connect provides lower latency"
    }
  }
}

output "cost_breakdown" {
  description = "Estimasi cost untuk networking components"
  value = {
    nat_gateway_monthly = "~$45 USD"
    vpn_connection_monthly = "~$36 USD"  
    data_transfer_estimate = "~$10-20 USD (depends on usage)"
    total_monthly_estimate = "~$91-101 USD"
    # Free tier eligible components
    free_components = [
      "VPC", "Subnets", "Route Tables", "Internet Gateway",
      "Security Groups", "NACLs", "VPC Endpoints (first 1M calls)"
    ]
    cost_optimization_notes = [
      "Single NAT Gateway instead of per-AZ",
      "VPN instead of Direct Connect",
      "Minimal data transfer untuk simulasi"
    ]
  }
}
