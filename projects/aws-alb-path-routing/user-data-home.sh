#!/bin/bash
set -e

apt-get update
apt-get install -y apache2

systemctl start apache2
systemctl enable apache2

cat > /var/www/html/index.html <<'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>Home Server</title>
</head>
<body style="background-color:lightblue;text-align:center;">
    <h1>Welcome to Home Server</h1>
    <h2>AWS Application Load Balancer</h2>
    <h3>Path Based Routing - Default Page</h3>
    <p>Project by Deepak Tripathi</p>
</body>
</html>
EOF
