# Lesson 08 S3 API Demo

Tiny Flask API that runs on EC2 and reads one private object from S3.

For class, publish this app to:

```text
https://github.com/ultimatepritam/devops-demo-api.git
branch: lesson-08-s3-api
```

Expected S3 object:

```text
book-catalog.json
```

## Environment Variables

```text
AWS_REGION=ap-south-1
S3_BUCKET=<private-object-bucket-name>
S3_KEY=book-catalog.json
PORT=5000
```

## Run On EC2

```bash
git clone -b lesson-08-s3-api https://github.com/ultimatepritam/devops-demo-api.git
cd devops-demo-api

python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

export AWS_REGION=ap-south-1
export S3_BUCKET=<private-object-bucket-name>
export S3_KEY=book-catalog.json
export PORT=5000

python app.py
```

Test from EC2:

```bash
curl http://localhost:5000/health
curl http://localhost:5000/s3-object
```

Test from laptop after Security Group port `5000` is open:

```bash
curl http://<ec2-public-ip>:5000/health
curl http://<ec2-public-ip>:5000/s3-object
```

## IAM Teaching Point

The app should not hardcode AWS access keys.

On EC2, attach an IAM role to the instance. The role should allow only the S3 actions and bucket paths the app needs.
