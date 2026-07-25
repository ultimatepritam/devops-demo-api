# Lesson 11 CI/CD Demo API

This branch extends the Lesson 10 Flask and Redis application with:

- Python unit tests
- a GitHub Actions CI job
- OIDC authentication from GitHub to AWS
- an immutable Docker image pushed to Amazon ECR
- an automated ECS/Fargate service update

## Run Locally

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python -m unittest discover -s tests -v
docker compose up -d --build --wait
curl http://localhost:5000/health
curl http://localhost:5000/visits
docker compose down -v
```

## Pipeline

```text
push or pull request
        |
        v
unit tests -> Compose integration test
        |
        v
OIDC short-lived AWS credentials
        |
        v
linux/amd64 image -> ECR -> new ECS task definition -> ECS service
```

Pull requests run CI only. Merging a pull request creates a push to `main`,
which runs CI again and then deploys. A manual workflow dispatch deploys only
when it runs from `main`. The AWS infrastructure must exist before deployment.
