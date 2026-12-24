#!/bin/bash
set -e

apt-get update
apt-get install -y apache2

systemctl start apache2
systemctl enable apache2

mkdir -p /var/www/html/azure

cat > /var/www/html/azure/index.html <<'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>Azure Server</title>
</head>
<body style="background-color:skyblue;text-align:center;">
    <h1>Welcome to Azure Server</h1>
    <h2>AWS ALB Path Based Routing</h2>
    <h3>Request Path: /azure/</h3>
    <p>Project by Deepak Tripathi</p>
</body>
</html>
EOF
