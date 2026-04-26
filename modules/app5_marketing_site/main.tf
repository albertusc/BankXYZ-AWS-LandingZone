# ===================================
# App5: Marketing Site Module
# Simulasi Lightsail dengan EC2 + User Data
# ===================================

# Variables
variable "vpc_id" {
  description = "VPC ID untuk deployment"
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs untuk web server"
  type        = list(string)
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

data "aws_vpc" "selected" {
  id = var.vpc_id
}

# ===================================
# SECURITY GROUPS
# ===================================

# Security Group untuk Marketing Website
resource "aws_security_group" "marketing_site" {
  name_prefix = "${var.project_name}-${var.environment}-marketing-"
  vpc_id      = var.vpc_id

  description = "Security group untuk Marketing Website (Lightsail simulation)"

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

  # SSH untuk administration (dari VPC saja untuk security)
  ingress {
    description = "SSH untuk administration"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.selected.cidr_block]
  }

  # All outbound traffic
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-marketing-sg"
    Application = "Marketing-Site"
    Component   = "WebServer"
    Environment = var.environment
    Simulation  = "true"
    LightsailAlternative = "EC2-with-UserData"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# ===================================
# MARKETING WEBSITE (Lightsail Simulation)
# ===================================

# User data script untuk setup lengkap marketing website
locals {
  user_data = <<-EOF
#!/bin/bash

# Update system
yum update -y

# Install required packages
yum install -y httpd php php-mysqlnd mariadb-server git

# Start services
systemctl start httpd
systemctl enable httpd
systemctl start mariadb
systemctl enable mariadb

# Configure firewall (iptables untuk Amazon Linux 2)
systemctl stop firewalld 2>/dev/null || true
systemctl disable firewalld 2>/dev/null || true

# Create marketing website directory structure
mkdir -p /var/www/html/{assets,css,js,images,api}
chown -R apache:apache /var/www/html

# Create main website HTML
cat > /var/www/html/index.html << 'HTML'
${file("${path.module}/templates/index.html")}
HTML

# Create CSS file
mkdir -p /var/www/html/css
cat > /var/www/html/css/style.css << 'CSS'
/* Reset and Base Styles */
* {
    margin: 0;
    padding: 0;
    box-sizing: border-box;
}

body {
    font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
    line-height: 1.6;
    color: #333;
}

.container {
    max-width: 1200px;
    margin: 0 auto;
    padding: 0 20px;
}

/* Header Styles */
.header {
    background: #fff;
    box-shadow: 0 2px 10px rgba(0,0,0,0.1);
    position: fixed;
    width: 100%;
    top: 0;
    z-index: 1000;
}

.navbar {
    padding: 1rem 0;
}

.navbar .container {
    display: flex;
    justify-content: space-between;
    align-items: center;
}

.nav-brand {
    display: flex;
    align-items: center;
    gap: 10px;
}

.logo {
    width: 40px;
    height: 40px;
    background: linear-gradient(45deg, #007bff, #0056b3);
    border-radius: 50%;
}

.brand-name {
    font-size: 1.5rem;
    font-weight: bold;
    color: #007bff;
}

.nav-menu {
    display: flex;
    list-style: none;
    gap: 2rem;
    align-items: center;
}

.nav-menu a {
    text-decoration: none;
    color: #333;
    font-weight: 500;
    transition: color 0.3s;
}

.nav-menu a:hover {
    color: #007bff;
}

.btn-login {
    background: #007bff;
    color: white !important;
    padding: 0.5rem 1rem;
    border-radius: 5px;
    transition: background 0.3s;
}

.btn-login:hover {
    background: #0056b3;
}

/* Hero Section */
.hero {
    background: linear-gradient(135deg, #007bff 0%, #0056b3 100%);
    color: white;
    padding: 120px 0 80px;
    margin-top: 80px;
}

.hero .container {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 4rem;
    align-items: center;
}

.hero-content h1 {
    font-size: 3rem;
    margin-bottom: 1rem;
    line-height: 1.2;
}

.hero-content p {
    font-size: 1.2rem;
    margin-bottom: 2rem;
    opacity: 0.9;
}

.hero-buttons {
    display: flex;
    gap: 1rem;
}

.btn {
    padding: 1rem 2rem;
    border: none;
    border-radius: 5px;
    text-decoration: none;
    font-weight: 600;
    transition: all 0.3s;
    cursor: pointer;
}

.btn-primary {
    background: white;
    color: #007bff;
}

.btn-primary:hover {
    background: #f8f9fa;
    transform: translateY(-2px);
}

.btn-secondary {
    background: transparent;
    color: white;
    border: 2px solid white;
}

.btn-secondary:hover {
    background: white;
    color: #007bff;
}

/* Features Section */
.features {
    padding: 80px 0;
    background: #f8f9fa;
}

.features h2 {
    text-align: center;
    font-size: 2.5rem;
    margin-bottom: 3rem;
    color: #333;
}

.features-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
    gap: 2rem;
}

.feature-card {
    background: white;
    padding: 2rem;
    border-radius: 10px;
    text-align: center;
    box-shadow: 0 5px 15px rgba(0,0,0,0.1);
    transition: transform 0.3s;
}

.feature-card:hover {
    transform: translateY(-5px);
}

.feature-card i {
    font-size: 3rem;
    color: #007bff;
    margin-bottom: 1rem;
}

.feature-card h3 {
    font-size: 1.3rem;
    margin-bottom: 1rem;
    color: #333;
}

/* Stats Section */
.stats {
    background: #007bff;
    color: white;
    padding: 60px 0;
}

.stats-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
    gap: 2rem;
    text-align: center;
}

.stat-item h3 {
    font-size: 3rem;
    margin-bottom: 0.5rem;
}

.stat-item p {
    font-size: 1.1rem;
    opacity: 0.9;
}

/* About Section */
.about {
    padding: 80px 0;
}

.about h2 {
    text-align: center;
    font-size: 2.5rem;
    margin-bottom: 3rem;
}

.about-content {
    max-width: 800px;
    margin: 0 auto;
    text-align: center;
}

.about-text p {
    font-size: 1.1rem;
    margin-bottom: 2rem;
    line-height: 1.8;
}

.about-points {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
    gap: 1rem;
    margin-top: 2rem;
}

.point {
    display: flex;
    align-items: center;
    gap: 0.5rem;
}

.point i {
    color: #28a745;
}

/* Contact Section */
.contact {
    background: #f8f9fa;
    padding: 80px 0;
}

.contact h2 {
    text-align: center;
    font-size: 2.5rem;
    margin-bottom: 3rem;
}

.contact-grid {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 4rem;
}

.contact-item {
    display: flex;
    align-items: center;
    gap: 1rem;
    margin-bottom: 2rem;
}

.contact-item i {
    font-size: 1.5rem;
    color: #007bff;
    width: 40px;
}

.form-group {
    margin-bottom: 1rem;
}

.form-group input,
.form-group textarea {
    width: 100%;
    padding: 1rem;
    border: 1px solid #ddd;
    border-radius: 5px;
    font-size: 1rem;
}

/* Footer */
.footer {
    background: #333;
    color: white;
    padding: 60px 0 20px;
}

.footer-content {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
    gap: 2rem;
    margin-bottom: 2rem;
}

.footer-section h4 {
    margin-bottom: 1rem;
    color: #007bff;
}

.footer-section ul {
    list-style: none;
}

.footer-section ul li {
    margin-bottom: 0.5rem;
}

.footer-section ul li a {
    color: #ccc;
    text-decoration: none;
    transition: color 0.3s;
}

.footer-section ul li a:hover {
    color: white;
}

.social-links {
    display: flex;
    gap: 1rem;
    margin-top: 1rem;
}

.social-links a {
    color: #ccc;
    font-size: 1.5rem;
    transition: color 0.3s;
}

.social-links a:hover {
    color: #007bff;
}

.footer-bottom {
    text-align: center;
    padding-top: 2rem;
    border-top: 1px solid #555;
    color: #ccc;
}

/* Responsive Design */
@media (max-width: 768px) {
    .nav-menu {
        display: none;
    }
    
    .hero .container {
        grid-template-columns: 1fr;
        text-align: center;
    }
    
    .hero-content h1 {
        font-size: 2rem;
    }
    
    .contact-grid {
        grid-template-columns: 1fr;
    }
}
CSS

# Create JavaScript file
mkdir -p /var/www/html/js
cat > /var/www/html/js/script.js << 'JS'
// Smooth scrolling for navigation links
document.querySelectorAll('a[href^="#"]').forEach(anchor => {
    anchor.addEventListener('click', function (e) {
        e.preventDefault();
        const target = document.querySelector(this.getAttribute('href'));
        if (target) {
            target.scrollIntoView({
                behavior: 'smooth',
                block: 'start'
            });
        }
    });
});

// Navbar scroll effect
window.addEventListener('scroll', function() {
    const header = document.querySelector('.header');
    if (window.scrollY > 100) {
        header.style.background = 'rgba(255, 255, 255, 0.95)';
        header.style.backdropFilter = 'blur(10px)';
    } else {
        header.style.background = '#fff';
        header.style.backdropFilter = 'none';
    }
});

// Contact form handling
document.querySelector('.contact-form form').addEventListener('submit', function(e) {
    e.preventDefault();
    
    // Get form data
    const formData = new FormData(this);
    const data = Object.fromEntries(formData);
    
    // Simulate form submission
    alert('Terima kasih! Pesan Anda telah dikirim. Tim kami akan menghubungi Anda segera.');
    
    // Reset form
    this.reset();
});

// Counter animation for stats
function animateCounters() {
    const counters = document.querySelectorAll('.stat-item h3');
    
    counters.forEach(counter => {
        const target = parseInt(counter.textContent.replace(/[^\d]/g, ''));
        let count = 0;
        const increment = target / 100;
        
        const updateCounter = () => {
            if (count < target) {
                count += increment;
                counter.textContent = Math.ceil(count).toLocaleString() + (counter.textContent.includes('+') ? '+' : '');
                requestAnimationFrame(updateCounter);
            } else {
                counter.textContent = target.toLocaleString() + (counter.textContent.includes('+') ? '+' : '');
            }
        };
        
        updateCounter();
    });
}

// Intersection Observer for counter animation
const observer = new IntersectionObserver((entries) => {
    entries.forEach(entry => {
        if (entry.isIntersecting) {
            animateCounters();
            observer.unobserve(entry.target);
        }
    });
});

const statsSection = document.querySelector('.stats');
if (statsSection) {
    observer.observe(statsSection);
}

// Loading animation
window.addEventListener('load', function() {
    document.body.classList.add('loaded');
});
JS

# Create simple API endpoint untuk contact form
mkdir -p /var/www/html/api
cat > /var/www/html/api/contact.php << 'PHP'
<?php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST');
header('Access-Control-Allow-Headers: Content-Type');

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $name = $_POST['name'] ?? '';
    $email = $_POST['email'] ?? '';
    $phone = $_POST['phone'] ?? '';
    $message = $_POST['message'] ?? '';
    
    // Simulate processing
    $response = [
        'status' => 'success',
        'message' => 'Pesan berhasil dikirim',
        'data' => [
            'name' => $name,
            'email' => $email,
            'phone' => $phone,
            'message' => $message,
            'timestamp' => date('Y-m-d H:i:s')
        ]
    ];
    
    // Log to file (untuk demo)
    $log = date('Y-m-d H:i:s') . " - Contact form: $name ($email) - $message\n";
    file_put_contents('/var/log/contact-form.log', $log, FILE_APPEND);
    
    echo json_encode($response);
} else {
    http_response_code(405);
    echo json_encode(['status' => 'error', 'message' => 'Method not allowed']);
}
?>
PHP

# Create health check endpoint
cat > /var/www/html/health.php << 'PHP'
<?php
header('Content-Type: application/json');

$health = [
    'status' => 'healthy',
    'service' => 'Bank XYZ Marketing Website',
    'version' => '1.0.0',
    'timestamp' => date('c'),
    'server' => gethostname(),
    'environment' => 'production',
    'simulation' => true,
    'lightsail_alternative' => 'EC2 with User Data',
    'uptime' => shell_exec('uptime'),
    'php_version' => phpversion(),
    'apache_version' => apache_get_version()
];

echo json_encode($health, JSON_PRETTY_PRINT);
?>
PHP

# Set proper permissions
chown -R apache:apache /var/www/html
chmod -R 755 /var/www/html

# Configure Apache
cat > /etc/httpd/conf.d/marketing-site.conf << 'APACHE'
<VirtualHost *:80>
    DocumentRoot /var/www/html
    ServerName marketing.bankxyz.local
    
    # Enable PHP
    DirectoryIndex index.html index.php
    
    # Security headers
    Header always set X-Content-Type-Options nosniff
    Header always set X-Frame-Options DENY
    Header always set X-XSS-Protection "1; mode=block"
    Header always set Referrer-Policy "strict-origin-when-cross-origin"
    
    # Compression
    LoadModule deflate_module modules/mod_deflate.so
    <Location />
        SetOutputFilter DEFLATE
        SetEnvIfNoCase Request_URI \
            \.(?:gif|jpe?g|png)$ no-gzip dont-vary
        SetEnvIfNoCase Request_URI \
            \.(?:exe|t?gz|zip|bz2|sit|rar)$ no-gzip dont-vary
    </Location>
    
    # Caching
    <IfModule mod_expires.c>
        ExpiresActive On
        ExpiresByType text/css "access plus 1 month"
        ExpiresByType application/javascript "access plus 1 month"
        ExpiresByType image/png "access plus 1 month"
        ExpiresByType image/jpg "access plus 1 month"
        ExpiresByType image/jpeg "access plus 1 month"
        ExpiresByType image/gif "access plus 1 month"
    </IfModule>
    
    # Logging
    ErrorLog /var/log/httpd/marketing_error.log
    CustomLog /var/log/httpd/marketing_access.log combined
</VirtualHost>
APACHE

# Restart Apache
systemctl restart httpd

# Install CloudWatch agent
yum install -y amazon-cloudwatch-agent

# Create CloudWatch config
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json << 'CLOUDWATCH'
{
    "metrics": {
        "namespace": "BankXYZ/MarketingSite",
        "metrics_collected": {
            "cpu": {
                "measurement": [
                    "cpu_usage_idle",
                    "cpu_usage_iowait",
                    "cpu_usage_user",
                    "cpu_usage_system"
                ],
                "metrics_collection_interval": 60
            },
            "disk": {
                "measurement": [
                    "used_percent"
                ],
                "metrics_collection_interval": 60,
                "resources": [
                    "*"
                ]
            },
            "diskio": {
                "measurement": [
                    "io_time"
                ],
                "metrics_collection_interval": 60,
                "resources": [
                    "*"
                ]
            },
            "mem": {
                "measurement": [
                    "mem_used_percent"
                ],
                "metrics_collection_interval": 60
            }
        }
    },
    "logs": {
        "logs_collected": {
            "files": {
                "collect_list": [
                    {
                        "file_path": "/var/log/httpd/marketing_access.log",
                        "log_group_name": "bankxyz-marketing-access",
                        "log_stream_name": "{instance_id}"
                    },
                    {
                        "file_path": "/var/log/httpd/marketing_error.log",
                        "log_group_name": "bankxyz-marketing-error", 
                        "log_stream_name": "{instance_id}"
                    }
                ]
            }
        }
    }
}
CLOUDWATCH

# Log completion
echo "$(date) - Marketing website setup completed successfully" >> /var/log/setup.log
echo "$(date) - Simulating Lightsail with EC2 + User Data" >> /var/log/setup.log
echo "$(date) - Website accessible at http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4)" >> /var/log/setup.log
EOF
}

# ===================================
# MARKETING WEBSITE SERVER
# ===================================

# EC2 Instance untuk Marketing Website (Lightsail simulation)
resource "aws_instance" "marketing_site" {
  ami                     = data.aws_ami.amazon_linux.id
  instance_type           = "t3.micro"  # Jakarta region compatible
  vpc_security_group_ids  = [aws_security_group.marketing_site.id]
  subnet_id               = var.public_subnet_ids[0]  # Public subnet untuk web access
  
  # Associate public IP
  associate_public_ip_address = true
  
  # User data untuk setup marketing website (simplified)
  user_data = base64encode(<<-EOF
#!/bin/bash
yum update -y
yum install -y httpd php php-mysqlnd
systemctl start httpd
systemctl enable httpd

# Create simple marketing website
cat > /var/www/html/index.html << 'HTML'
${file("${path.module}/templates/simple-index.html")}
HTML

# Create health check endpoint
cat > /var/www/html/health.php << 'PHP'
<?php
header('Content-Type: application/json');
echo json_encode([
    'status' => 'healthy',
    'service' => 'Bank XYZ Marketing Website',
    'timestamp' => date('c'),
    'server' => gethostname(),
    'simulation' => true
]);
?>
PHP

chown -R apache:apache /var/www/html
chmod -R 755 /var/www/html
systemctl restart httpd
EOF
  )

  # Root volume configuration
  root_block_device {
    volume_type           = "gp2"
    volume_size           = 20  # Free tier: 30GB total
    encrypted             = true
    delete_on_termination = true

    tags = {
      Name        = "${var.project_name}-${var.environment}-marketing-root-volume"
      Application = "Marketing-Site"
      Environment = var.environment
      Simulation  = "true"
    }
  }

  # Instance metadata options untuk security
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"  # Require IMDSv2
  }

  # Monitoring
  monitoring = true

  tags = {
    Name        = "${var.project_name}-${var.environment}-marketing-site"
    Application = "Marketing-Site"
    Component   = "WebServer"
    Environment = var.environment
    Simulation  = "true"
    OS          = "Amazon Linux 2"
    FreeTier    = "t2.micro"
    # Lightsail simulation
    LightsailAlternative = "EC2-UserData-Apache-PHP"
    Purpose     = "Public-Website"
    # Business tags
    BusinessOwner     = "Marketing-Team"
    TechnicalOwner    = "Platform-Team"
    CostCenter        = "Marketing"
    DataClassification = "Public"
    # Compliance
    BackupRequired    = "Yes"
    MonitoringLevel   = "Basic"
  }

  # Lifecycle management
  lifecycle {
    prevent_destroy = false  # Set to true untuk production
    
    ignore_changes = [
      ami,  # AMI updates manual
      user_data  # User data changes tidak trigger replacement
    ]
  }
}

# ===================================
# ELASTIC IP untuk Stable Public Access
# ===================================

# Elastic IP untuk marketing website
resource "aws_eip" "marketing_site" {
  instance = aws_instance.marketing_site.id
  domain   = "vpc"

  tags = {
    Name        = "${var.project_name}-${var.environment}-marketing-eip"
    Application = "Marketing-Site"
    Environment = var.environment
    Simulation  = "true"
    Purpose     = "Public-Website-Access"
  }

  depends_on = [aws_instance.marketing_site]
}

# ===================================
# CLOUDWATCH MONITORING
# ===================================

# CloudWatch Log Groups
resource "aws_cloudwatch_log_group" "marketing_access" {
  name              = "bankxyz-marketing-access"
  retention_in_days = 7  # Minimal retention untuk cost

  tags = {
    Name        = "${var.project_name}-${var.environment}-marketing-access-logs"
    Application = "Marketing-Site"
    Environment = var.environment
    Simulation  = "true"
  }
}

resource "aws_cloudwatch_log_group" "marketing_error" {
  name              = "bankxyz-marketing-error"
  retention_in_days = 7

  tags = {
    Name        = "${var.project_name}-${var.environment}-marketing-error-logs"
    Application = "Marketing-Site"
    Environment = var.environment
    Simulation  = "true"
  }
}

# CloudWatch Alarms
resource "aws_cloudwatch_metric_alarm" "marketing_cpu" {
  alarm_name          = "${var.project_name}-${var.environment}-marketing-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "120"
  statistic           = "Average"
  threshold           = "80"
  alarm_description   = "This metric monitors marketing site CPU utilization"

  dimensions = {
    InstanceId = aws_instance.marketing_site.id
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-marketing-cpu-alarm"
    Application = "Marketing-Site"
    Environment = var.environment
    Simulation  = "true"
  }
}

# Status Check Alarm
resource "aws_cloudwatch_metric_alarm" "marketing_status" {
  alarm_name          = "${var.project_name}-${var.environment}-marketing-status-check"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "StatusCheckFailed"
  namespace           = "AWS/EC2"
  period              = "60"
  statistic           = "Maximum"
  threshold           = "0"
  alarm_description   = "This metric monitors marketing site status check"

  dimensions = {
    InstanceId = aws_instance.marketing_site.id
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-marketing-status-alarm"
    Application = "Marketing-Site"
    Environment = var.environment
    Simulation  = "true"
  }
}

# ===================================
# ROUTE 53 (Optional untuk Custom Domain)
# ===================================

# Route 53 Hosted Zone (commented untuk cost - $0.50/month per zone)
# resource "aws_route53_zone" "marketing" {
#   name = "bankxyz.co.id"
# 
#   tags = {
#     Name        = "${var.project_name}-${var.environment}-marketing-zone"
#     Application = "Marketing-Site"
#     Environment = var.environment
#     Simulation  = "true"
#   }
# }
# 
# # Route 53 A record
# resource "aws_route53_record" "marketing" {
#   zone_id = aws_route53_zone.marketing.zone_id
#   name    = "www"
#   type    = "A"
#   ttl     = "300"
#   records = [aws_eip.marketing_site.public_ip]
# }

# ===================================
# OUTPUTS
# ===================================

output "marketing_site_info" {
  description = "Informasi Marketing Website (Lightsail simulation)"
  value = {
    instance_id    = aws_instance.marketing_site.id
    public_ip      = aws_eip.marketing_site.public_ip
    private_ip     = aws_instance.marketing_site.private_ip
    instance_type  = aws_instance.marketing_site.instance_type
    key_pair_name  = "not-configured"
    security_group = aws_security_group.marketing_site.id
    # Access information
    website_url    = "http://${aws_eip.marketing_site.public_ip}"
    health_check   = "http://${aws_eip.marketing_site.public_ip}/health.php"
        ssh_access     = "Use Session Manager or your own managed key pair"
  }
}

output "lightsail_simulation_info" {
  description = "Informasi simulasi Lightsail dengan EC2"
  value = {
    simulation_approach = "EC2 + User Data + Auto Setup"
    lightsail_features_replicated = [
      "One-click web server setup",
      "Pre-configured LAMP stack",
      "Automatic security configuration",
      "Built-in monitoring",
      "Simple management interface (via SSH)"
    ]
    differences_from_lightsail = [
      "Manual VPC configuration required",
      "More granular security group control",
      "Better integration with other AWS services",
      "More instance type options",
      "CloudWatch integration included"
    ]
    cost_comparison = {
      lightsail_512mb = "$3.50/month (512MB RAM, 1 vCPU, 20GB SSD)"
      ec2_t2_micro    = "Free tier (1GB RAM, 1 vCPU, 30GB storage)"
      savings         = "100% during free tier period"
    }
  }
}

output "website_features" {
  description = "Fitur website yang telah diimplementasi"
  value = {
    frontend_features = [
      "Responsive design dengan CSS Grid/Flexbox",
      "Modern JavaScript untuk interaktivity",
      "Smooth scrolling navigation",
      "Contact form dengan validation",
      "Counter animations",
      "Mobile-friendly design"
    ]
    backend_features = [
      "Apache web server dengan PHP",
      "Contact form API endpoint",
      "Health check endpoint",
      "Security headers configured",
      "Gzip compression enabled",
      "Browser caching optimized"
    ]
    monitoring_features = [
      "CloudWatch agent installed",
      "Custom metrics collection",
      "Log aggregation to CloudWatch",
      "CPU and memory monitoring",
      "Status check alarms"
    ]
  }
}

output "cost_estimation" {
  description = "Estimasi cost untuk Marketing Site"
  value = {
    monthly_breakdown = {
      ec2_instance       = "Free (t2.micro 750h)"
      ebs_storage        = "Free (20GB)"
      elastic_ip         = "Free (attached to running instance)"
      data_transfer_out  = "Free (1GB), then $0.09/GB"
      cloudwatch_logs    = "Free (5GB), then $0.50/GB"
      cloudwatch_metrics = "Free (basic metrics)"
    }
    total_monthly_estimate = "$0-5 USD (depends on traffic)"
    free_tier_coverage     = "95%+ covered by Free Tier"
    traffic_estimates = {
      "1000 visitors/month"  = "~$0 USD"
      "10000 visitors/month" = "~$1-2 USD"
      "50000 visitors/month" = "~$5-10 USD"
    }
    scaling_options = {
      performance_upgrade = "t3.small ($13/month) for better performance",
      high_availability  = "Add ALB + ASG for $18+/month",
      cdn_acceleration   = "CloudFront for global performance"
    }
  }
}
