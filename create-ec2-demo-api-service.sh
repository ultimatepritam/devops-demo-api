#!/bin/bash
set -euo pipefail

APP_USER="$(whoami)"
APP_GROUP="$(id -gn)"
APP_DIR="$(cd "$(dirname "$0")" && pwd)"
UNIT_FILE="/etc/systemd/system/ec2-demo-api.service"

if [ ! -f "$APP_DIR/start-api.sh" ]; then
  echo "Missing $APP_DIR/start-api.sh"
  echo "Create the project and start script before registering the service."
  exit 1
fi

if [ ! -x "$APP_DIR/start-api.sh" ]; then
  echo "Making start-api.sh executable..."
  chmod +x "$APP_DIR/start-api.sh"
fi

sudo tee "$UNIT_FILE" > /dev/null <<EOF
[Unit]
Description=EC2 Flask Demo API for Lesson 07
After=network.target

[Service]
Type=simple
User=$APP_USER
Group=$APP_GROUP
WorkingDirectory=$APP_DIR
ExecStart=$APP_DIR/start-api.sh
Restart=always
RestartSec=3
Environment=PYTHONUNBUFFERED=1
Environment=PORT=5000

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable --now ec2-demo-api
systemctl status ec2-demo-api --no-pager
