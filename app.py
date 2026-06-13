import os
from datetime import datetime
from pathlib import Path

from flask import Flask

LOG_FILE = Path("logs/service.log")
LOG_FILE.parent.mkdir(exist_ok=True)

app = Flask(__name__)


def log(message):
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    with LOG_FILE.open("a", encoding="utf-8") as file:
        file.write(f"{timestamp} {message}\n")


@app.get("/")
def home():
    log("GET /")
    return "lesson-07-ec2-demo-api is running\n"


@app.get("/health")
def health():
    log("GET /health")
    return "healthy\n"


@app.get("/hello")
def hello():
    log("GET /hello")
    return "Hello from EC2\n"


@app.get("/version")
def version():
    log("GET /version")
    return "lesson-07 version 1.0.0\n"


@app.get("/crash")
def crash():
    log("GET /crash - crashing now")
    os._exit(1)


if __name__ == "__main__":
    port = int(os.environ.get("PORT", "5000"))
    app.run(host="0.0.0.0", port=port, debug=False, use_reloader=False)
