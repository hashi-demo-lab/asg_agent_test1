locals {
  common_tags = {
    Environment = var.environment
    Project     = "asg-alb-infrastructure"
    Application = "web-application"
    ManagedBy   = "Terraform"
    Owner       = "DevOps"
    CostCenter  = "Development"
    CreatedDate = timestamp()
  }

  # Naming prefix for resources
  name_prefix = "${var.environment}-${var.project_name}"

  # User Data Script for Web Server Initialization
  user_data = <<-EOT
    #!/bin/bash
    # Update system
    dnf update -y

    # Install and configure httpd
    dnf install -y httpd

    # Create a simple web page with instance metadata
    INSTANCE_ID=$(ec2-metadata --instance-id | cut -d " " -f 2)
    AVAILABILITY_ZONE=$(ec2-metadata --availability-zone | cut -d " " -f 2)

    cat > /var/www/html/index.html <<EOF
    <!DOCTYPE html>
    <html>
    <head>
        <title>ASG Demo - ${var.environment}</title>
        <style>
            body { font-family: Arial, sans-serif; margin: 40px; background-color: #f0f0f0; }
            .container { background-color: white; padding: 20px; border-radius: 8px; box-shadow: 0 2px 4px rgba(0,0,0,0.1); }
            h1 { color: #232f3e; }
            .info { background-color: #e8f4f8; padding: 15px; border-left: 4px solid #00a1c9; margin: 10px 0; }
            code { background-color: #f4f4f4; padding: 2px 6px; border-radius: 3px; }
        </style>
    </head>
    <body>
        <div class="container">
            <h1>🚀 ASG + ALB Infrastructure Demo</h1>
            <p>This instance is part of an auto-scaling group behind an Application Load Balancer.</p>
            <div class="info">
                <p><strong>Instance ID:</strong> <code>$INSTANCE_ID</code></p>
                <p><strong>Availability Zone:</strong> <code>$AVAILABILITY_ZONE</code></p>
                <p><strong>Environment:</strong> <code>${var.environment}</code></p>
                <p><strong>Region:</strong> <code>${var.region}</code></p>
            </div>
        </div>
    </body>
    </html>
    EOF

    # Start and enable httpd
    systemctl start httpd
    systemctl enable httpd

    # Configure CloudWatch Logs (optional)
    dnf install -y amazon-cloudwatch-agent
  EOT
}
