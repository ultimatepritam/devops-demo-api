import os

import redis
from flask import Flask, jsonify
from redis.exceptions import RedisError

app = Flask(__name__)

APP_VERSION = os.getenv("APP_VERSION", "dev")
REDIS_HOST = os.getenv("REDIS_HOST", "localhost")
REDIS_PORT = int(os.getenv("REDIS_PORT", "6379"))

redis_client = redis.Redis(
    host=REDIS_HOST,
    port=REDIS_PORT,
    decode_responses=True,
    socket_connect_timeout=2,
    socket_timeout=2,
)


@app.get("/")
def index():
    return jsonify(
        {
            "service": "devops-demo-api",
            "version": APP_VERSION,
            "endpoints": ["/health", "/hello", "/version", "/visits"],
        }
    )


@app.get("/health")
def health():
    return jsonify({"status": "ok"})


@app.get("/hello")
def hello():
    return jsonify({"message": "Hello from the DevOps demo API"})


@app.get("/version")
def version():
    return jsonify({"version": APP_VERSION})


@app.get("/visits")
def visits():
    try:
        count = redis_client.incr("devops-demo-api:visits")
    except RedisError as error:
        app.logger.error("Redis request failed: %s", error)
        return (
            jsonify(
                {
                    "error": "Redis is unavailable",
                    "dependency": f"{REDIS_HOST}:{REDIS_PORT}",
                }
            ),
            503,
        )

    return jsonify({"visits": count})


if __name__ == "__main__":
    port = int(os.getenv("PORT", "5000"))
    app.run(host="0.0.0.0", port=port, debug=False)
