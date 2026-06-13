# Lesson 07 EC2 Demo API

Small Flask API for the EC2 hands-on deployment class.

This intentionally follows the Lesson 03 demo API style: plain text responses, a local log file, and a `/crash` endpoint for process/debugging discussion.

The app binds to `0.0.0.0` and uses port `5000` by default so it can be tested from outside the EC2 instance after the Security Group allows the app port.

## Endpoints

```text
GET /
GET /health
GET /hello
GET /version
GET /crash
```

## Files

```text
app.py                              Flask API used in the EC2 demo
requirements.txt                    Python dependency list
start-api.sh                        Starts the app from the project virtual environment
create-ec2-demo-api-service.sh      Registers and starts a systemd service
cleanup-ec2-demo-api-service.sh     Removes the systemd service
ec2-demo-api.service.template       Static service template for explanation
README.md                           This file
```

## Run Locally

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python app.py
```

Test:

```bash
curl http://localhost:5000/health
curl http://localhost:5000/hello
tail -f logs/service.log
```

## Run With Start Script

```bash
chmod +x start-api.sh
./start-api.sh
```

From another terminal:

```bash
curl http://localhost:5000/health
```

## Optional Systemd Service

Use this only after students understand the foreground `python app.py` version.

Register and start the service:

```bash
./create-ec2-demo-api-service.sh
```

Check status and logs:

```bash
systemctl status ec2-demo-api --no-pager
journalctl -u ec2-demo-api -n 50 --no-pager
curl http://localhost:5000/health
```

Restart or stop:

```bash
sudo systemctl restart ec2-demo-api
sudo systemctl stop ec2-demo-api
```

Remove the service:

```bash
./cleanup-ec2-demo-api-service.sh
```

## EC2 Notes

On EC2, install Python and Git first:

```bash
sudo apt update
sudo apt install -y python3-pip python3-venv git
```

Then clone or copy this app, install requirements, and run:

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python app.py
```

From your laptop or browser, test:

```text
http://<ec2-public-ip>:5000/health
```

## Debugging Demo

The app writes request logs to:

```text
logs/service.log
```

Use this while teaching:

```bash
tail -f logs/service.log
```

The `/crash` endpoint intentionally stops the process:

```bash
curl http://localhost:5000/crash
```

Use it only when you want to demonstrate that a process can stop and must be restarted. If running under systemd, the service will restart automatically.
