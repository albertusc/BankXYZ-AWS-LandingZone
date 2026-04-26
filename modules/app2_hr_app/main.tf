# ===================================
# App2: HR Application Module
# Deploys a Windows Server for the HR Management System
# ===================================

# ===================================
# VARIABLES
# ===================================

variable "vpc_id" {
  description = "The VPC ID to deploy resources into"
  type        = string
}

variable "public_subnet_id" {
  description = "The public subnet ID to deploy the EC2 instance into"
  type        = string
}

# ===================================
# DATA SOURCES
# ===================================

# Look up the latest Windows Server 2019 AMI
data "aws_ami" "windows_server" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["Windows_Server-2019-English-Full-Base-*"]
  }
}

# ===================================
# RESOURCES
# ===================================

# Security group to allow RDP access from anywhere
resource "aws_security_group" "hr_app_rdp_sg" {
  name        = "hr-app-rdp-sg"
  description = "Allow RDP inbound traffic for HR App"
  vpc_id      = var.vpc_id

  ingress {
    description = "RDP from anywhere"
    from_port   = 3389
    to_port     = 3389
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # WARNING: Not recommended for production. Should be restricted to specific IPs.
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "hr-app-rdp-sg"
  }
}

# EC2 Instance for the HR Management System
resource "aws_instance" "hr_app_server" {
  ami           = data.aws_ami.windows_server.id
  instance_type = "t2.medium" # Windows Server needs a bit more memory
  vpc_security_group_ids = [aws_security_group.hr_app_rdp_sg.id]
  subnet_id     = var.public_subnet_id
  associate_public_ip_address = true # Ensure it gets a public IP

  tags = {
    Name = "HR Management System"
    App  = "HR App"
  }
}

# ===================================
# OUTPUTS
# ===================================

output "hr_app_public_ip" {
  description = "Public IP address of the HR Management System EC2 instance."
  value       = aws_instance.hr_app_server.public_ip
}

output "hr_app_instance_id" {
  description = "ID of the HR Management System EC2 instance."
  value       = aws_instance.hr_app_server.id
}

output "hr_application_info" {
  description = "Informasi HR Application Server"
  value = {
    instance_id    = aws_instance.hr_app.id
    private_ip     = aws_instance.hr_app.private_ip
    elastic_ip     = aws_eip.hr_app.public_ip
    instance_type  = aws_instance.hr_app.instance_type
    key_pair_name  = "not-configured"
    security_group = aws_security_group.hr_app.id
    # Access information
    rdp_access     = "Use Session Manager or a managed key workflow"
    internal_url   = "http://${aws_instance.hr_app.private_ip}"
  }
}

output "migration_simulation_info" {
  description = "Informasi simulasi migrasi Rehost"
  value = {
    migration_type = "Rehost (Lift and Shift)"
    migration_tool = "AWS MGN (Application Migration Service)"
    original_env   = "On-Premise Windows Server"
    current_env    = "AWS EC2 Windows"
    benefits = [
      "Reduced infrastructure maintenance",
      "Improved disaster recovery capabilities",
      "Scalable compute resources",
      "Enhanced security with AWS",
      "Cost optimization opportunities"
    ]
    next_steps = [
      "Optimize instance sizing based on actual usage",
      "Implement automated patching",
      "Configure detailed monitoring",
      "Set up automated backups",
      "Consider containerization for future"
    ]
  }
}

output "cost_estimation" {
  description = "Estimasi cost untuk HR Application"
  value = {
    monthly_breakdown = {
      ec2_instance       = "Free (t2.micro 750h)"
      ebs_storage        = "Free (30GB)"
      elastic_ip         = "Free (attached to running instance)"
      cloudwatch_metrics = "Free (basic monitoring)"
      backup_storage     = "~$1-2 USD (depends on data size)"
    }
    total_monthly_estimate = "~$1-2 USD (mostly backup storage)"
    free_tier_coverage     = "98% covered by Free Tier"
    production_considerations = {
      larger_instance    = "+$17-35/month (t3.small/medium)"
      enhanced_monitoring = "+$1-2/month"
      additional_storage  = "+$0.10/GB/month"
      backup_scaling     = "+$0.05/GB/month"
    }
    rehost_benefits = {
      infrastructure_savings = "No physical server maintenance",
      disaster_recovery      = "Built-in AWS backup and recovery",
      scalability           = "Can scale up/down based on demand",
      security              = "AWS security features and compliance"
    }
  }
}
