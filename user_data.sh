#!/bin/bash
set -euo pipefail

dnf update -y
dnf install -y nginx

# Fetch IMDSv2 token and instance metadata
TOKEN=$(curl -sX PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
INSTANCE_ID=$(curl -sH "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)
AZ=$(curl -sH "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/availability-zone)

cat <<EOF > /usr/share/nginx/html/index.html
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <title>HA AWS Web Tier</title>
  <style>
    body { font-family: system-ui, sans-serif; background: #0f172a; color: #f8fafc; display: grid; place-items: center; min-height: 100vh; margin: 0; }
    .box { background: #1e293b; border: 1px solid #334155; border-radius: 12px; padding: 2rem 2.5rem; max-width: 520px; }
    code { color: #38bdf8; font-weight: 700; }
  </style>
</head>
<body>
  <div class="box">
    <h1>High-Availability EC2 + ALB</h1>
    <p>Instance ID: <code>${INSTANCE_ID}</code></p>
    <p>Availability Zone: <code>${AZ}</code></p>
    <p>Managed via Terraform &amp; AWS SSM (SSH-less).</p>
  </div>
</body>
</html>
EOF

cat <<'EOF' > /etc/nginx/conf.d/health.conf
server {
    listen 80 default_server;
    root /usr/share/nginx/html;
    index index.html;

    location /health {
        access_log off;
        return 200 "OK\n";
        add_header Content-Type text/plain;
    }
}
EOF

rm -f /etc/nginx/conf.d/default.conf || true
systemctl enable --now nginx
