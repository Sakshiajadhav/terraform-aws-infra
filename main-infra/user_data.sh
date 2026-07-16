#!/bin/bash
# Phase 5 bootstrap script — runs once, automatically, on first boot of a new EC2 instance

# Log everything this script does to a file, so if something fails,
# you can SSH in and check /var/log/user-data.log to see exactly where
exec > /var/log/user-data.log 2>&1

echo "Starting user_data bootstrap..."

# Step 1: Update package lists and install system dependencies
apt-get update -y
apt-get install -y python3 python3-venv python3-pip git

# Step 2: Clone the Flask app repo
cd /home/ubuntu
git clone https://github.com/Sakshiajadhav/flask-app.git
chown -R ubuntu:ubuntu /home/ubuntu/flask-app

# Step 3: Create venv and install dependencies as the ubuntu user
cd /home/ubuntu/flask-app
sudo -u ubuntu python3 -m venv venv
sudo -u ubuntu /home/ubuntu/flask-app/venv/bin/pip install -r requirements.txt

# Step 4: Write the systemd unit file
cat > /etc/systemd/system/gunicorn.service << 'EOF'
[Unit]
Description=Gunicorn instance serving Flask status API
After=network.target

[Service]
User=ubuntu
Group=ubuntu
WorkingDirectory=/home/ubuntu/flask-app
Environment="PATH=/home/ubuntu/flask-app/venv/bin"
ExecStart=/home/ubuntu/flask-app/venv/bin/gunicorn --workers 2 --bind 0.0.0.0:8000 app:app
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

# Step 5: Reload systemd, enable and start the service
systemctl daemon-reload
systemctl enable gunicorn
systemctl start gunicorn

echo "user_data bootstrap complete."
