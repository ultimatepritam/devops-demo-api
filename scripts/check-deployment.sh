#!/usr/bin/env bash

set -euo pipefail

AWS_REGION="${AWS_REGION:-ap-south-1}"
ECS_CLUSTER="${ECS_CLUSTER:-devops-demo-api-cluster}"
ECS_SERVICE="${ECS_SERVICE:-devops-demo-api-cicd-service}"

TASK_ARN="$(aws ecs list-tasks \
  --cluster "$ECS_CLUSTER" \
  --service-name "$ECS_SERVICE" \
  --desired-status RUNNING \
  --query 'taskArns[0]' \
  --output text \
  --region "$AWS_REGION")"

if [[ "$TASK_ARN" == "None" ]]; then
  echo "No running task found for $ECS_SERVICE." >&2
  exit 1
fi

ENI_ID="$(aws ecs describe-tasks \
  --cluster "$ECS_CLUSTER" \
  --tasks "$TASK_ARN" \
  --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value | [0]' \
  --output text \
  --region "$AWS_REGION")"

PUBLIC_IP="$(aws ec2 describe-network-interfaces \
  --network-interface-ids "$ENI_ID" \
  --query 'NetworkInterfaces[0].Association.PublicIp' \
  --output text \
  --region "$AWS_REGION")"

echo "Task:      $TASK_ARN"
echo "Public IP: $PUBLIC_IP"

curl --fail --show-error "http://$PUBLIC_IP:5000/health"
echo
curl --fail --show-error "http://$PUBLIC_IP:5000/version"
echo
curl --fail --show-error "http://$PUBLIC_IP:5000/visits"
echo
curl --fail --show-error "http://$PUBLIC_IP:5000/visits"
echo
