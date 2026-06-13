#!/bin/bash
set -euo pipefail

sudo systemctl stop ec2-demo-api 2>/dev/null || true
sudo systemctl disable ec2-demo-api 2>/dev/null || true
sudo rm -f /etc/systemd/system/ec2-demo-api.service
sudo systemctl daemon-reload
sudo systemctl reset-failed

echo "ec2-demo-api systemd service removed."
echo "Project files were not deleted."
