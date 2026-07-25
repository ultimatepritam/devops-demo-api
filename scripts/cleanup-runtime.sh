#!/usr/bin/env bash

set -euo pipefail

AWS_REGION="${AWS_REGION:-ap-south-1}"
ECS_CLUSTER="${ECS_CLUSTER:-devops-demo-api-cluster}"
ECS_SERVICE="${ECS_SERVICE:-devops-demo-api-cicd-service}"

SERVICE_STATUS="$(aws ecs describe-services \
  --cluster "$ECS_CLUSTER" \
  --services "$ECS_SERVICE" \
  --query 'services[0].status' \
  --output text \
  --region "$AWS_REGION")"

if [[ "$SERVICE_STATUS" == "ACTIVE" ]]; then
  aws ecs update-service \
    --cluster "$ECS_CLUSTER" \
    --service "$ECS_SERVICE" \
    --desired-count 0 \
    --region "$AWS_REGION" >/dev/null

  aws ecs delete-service \
    --cluster "$ECS_CLUSTER" \
    --service "$ECS_SERVICE" \
    --force \
    --region "$AWS_REGION" >/dev/null

  aws ecs wait services-inactive \
    --cluster "$ECS_CLUSTER" \
    --services "$ECS_SERVICE" \
    --region "$AWS_REGION"
fi

CLUSTER_STATUS="$(aws ecs describe-clusters \
  --clusters "$ECS_CLUSTER" \
  --query 'clusters[0].status' \
  --output text \
  --region "$AWS_REGION")"

if [[ "$CLUSTER_STATUS" == "ACTIVE" ]]; then
  aws ecs delete-cluster \
    --cluster "$ECS_CLUSTER" \
    --region "$AWS_REGION" >/dev/null
fi

echo "Deleted the billable ECS service and classroom cluster."
echo "ECR, IAM/OIDC, task definitions, logs, and the Security Group were retained."
