#!/bin/bash
set -e

apt-get update
apt-get install -y apache2
systemctl enable --now apache2

cat > /var/www/html/index.html <<'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Deepak Cloud | WebServer-1</title>
<style>
* { box-sizing: border-box; }
body {
  margin: 0;
  font-family: Arial, sans-serif;
  background: linear-gradient(135deg,#020617,#172554);
  color: white;
  min-height: 100vh;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 24px;
}
.container {
  width: 100%;
  max-width: 850px;
  background: #0f172a;
  border: 1px solid #334155;
  border-radius: 24px;
  padding: 40px;
  box-shadow: 0 20px 60px #0005;
}
.header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  color: #38bdf8;
}
.status {
  background: #14532d;
  color: #86efac;
  padding: 8px 16px;
  border-radius: 30px;
}
h1 { font-size: clamp(26px,5vw,42px); }
p { color: #94a3b8; }
.server {
  background: #1e293b;
  border-left: 5px solid #38bdf8;
  padding: 24px;
  border-radius: 12px;
  margin-top: 30px;
}
.server h2 { color: #38bdf8; margin-top: 0; }
.grid {
  display: grid;
  grid-template-columns: repeat(auto-fit,minmax(180px,1fr));
  gap: 15px;
  margin-top: 20px;
}
.card {
  background: #0f172a;
  padding: 18px;
  border-radius: 10px;
  border: 1px solid #334155;
}
.card span {
  display: block;
  color: #94a3b8;
  font-size: 13px;
  margin-bottom: 8px;
}
footer {
  text-align: center;
  margin-top: 30px;
  color: #94a3b8;
  font-size: 13px;
}
</style>
</head>
<body>
<div class="container">
  <div class="header">
    <h3>DEEPAK CLOUD</h3>
    <span class="status">● ONLINE</span>
  </div>
  <h1>Welcome to my DevOps Lab</h1>
  <p>Secure VPC | Private EC2 | Application Load Balancer</p>
  <div class="server">
    <h2>WebServer-1</h2>
    <p>Availability Zone: ap-south-1a</p>
    <div class="grid">
      <div class="card"><span>Region</span>Mumbai</div>
      <div class="card"><span>Network</span>Private Subnet</div>
      <div class="card"><span>Operating System</span>Ubuntu Linux</div>
      <div class="card"><span>Web Server</span>Apache 2</div>
      <div class="card"><span>Public IP</span>Disabled</div>
      <div class="card"><span>Project</span>AWS Load Balancing</div>
    </div>
  </div>
  <footer>Designed by Deepak Tripathi | AWS &amp; DevOps Project</footer>
</div>
</body>
</html>
EOF

echo "WebServer-1 setup completed"
