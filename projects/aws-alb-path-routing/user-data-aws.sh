#!/bin/bash
set -e

apt-get update
apt-get install -y apache2

systemctl start apache2
systemctl enable apache2

mkdir -p /var/www/html/aws

cat > /var/www/html/aws/index.html <<'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>AWS Server</title>
</head>
<body style="background-color:orange;text-align:center;">
    <h1>Welcome to AWS Server</h1>
    <h2>AWS ALB Path Based Routing</h2>
    <h3>Request Path: /aws/</h3>
    <p>Project by Deepak Tripathi</p>
</body>
</html>
EOF
