import json
import os

import boto3
from botocore.exceptions import ClientError, NoCredentialsError
from flask import Flask, jsonify

app = Flask(__name__)

AWS_REGION = os.getenv("AWS_REGION", "ap-south-1")
S3_BUCKET = os.getenv("S3_BUCKET", "")
S3_KEY = os.getenv("S3_KEY", "book-catalog.json")

s3 = boto3.client("s3", region_name=AWS_REGION)


@app.get("/")
def index():
    return jsonify(
        {
            "service": "lesson-08-s3-api",
            "endpoints": ["/health", "/s3-object"],
            "bucket_configured": bool(S3_BUCKET),
            "region": AWS_REGION,
        }
    )


@app.get("/health")
def health():
    return jsonify({"status": "ok"})


@app.get("/s3-object")
def s3_object():
    if not S3_BUCKET:
        return jsonify({"error": "Set S3_BUCKET before reading from S3"}), 500

    try:
        response = s3.get_object(Bucket=S3_BUCKET, Key=S3_KEY)
        body = response["Body"].read().decode("utf-8")
    except NoCredentialsError:
        return jsonify({"error": "No AWS credentials or IAM role available"}), 500
    except ClientError as error:
        return (
            jsonify(
                {
                    "error": "S3 read failed",
                    "code": error.response.get("Error", {}).get("Code"),
                    "message": error.response.get("Error", {}).get("Message"),
                }
            ),
            500,
        )

    try:
        parsed = json.loads(body)
    except json.JSONDecodeError:
        parsed = body

    return jsonify({"bucket": S3_BUCKET, "key": S3_KEY, "content": parsed})


if __name__ == "__main__":
    port = int(os.getenv("PORT", "5000"))
    app.run(host="0.0.0.0", port=port, debug=False)
