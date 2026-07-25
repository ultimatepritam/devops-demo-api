#!/usr/bin/env bash

set -euo pipefail

AWS_REGION="${AWS_REGION:-ap-south-1}"
EXPECTED_ACCOUNT_ID="${EXPECTED_ACCOUNT_ID:-646580175013}"
ECR_REPOSITORY="${ECR_REPOSITORY:-devops-demo-api}"
ECS_CLUSTER="${ECS_CLUSTER:-devops-demo-api-cluster}"
ECS_SERVICE="${ECS_SERVICE:-devops-demo-api-cicd-service}"
LOG_GROUP="${LOG_GROUP:-/ecs/devops-demo-api-cicd}"
DEPLOY_ROLE="${DEPLOY_ROLE:-GitHubActionsDevOpsDemoDeployRole}"
SECURITY_GROUP_NAME="${SECURITY_GROUP_NAME:-devops-demo-api-cicd-sg}"
GITHUB_REPOSITORY="${GITHUB_REPOSITORY:-ultimatepritam/devops-demo-api}"
CLASSROOM_CIDR="${CLASSROOM_CIDR:-}"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
if [[ "$ACCOUNT_ID" != "$EXPECTED_ACCOUNT_ID" ]]; then
  echo "Refusing to continue: expected AWS account $EXPECTED_ACCOUNT_ID, got $ACCOUNT_ID." >&2
  exit 1
fi

if [[ -z "$CLASSROOM_CIDR" ]]; then
  CLASSROOM_CIDR="$(curl -fsS https://checkip.amazonaws.com)/32"
fi

ECR_REGISTRY="$ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com"
BOOTSTRAP_IMAGE="$ECR_REGISTRY/$ECR_REPOSITORY:bootstrap"
OIDC_PROVIDER_ARN="arn:aws:iam::$ACCOUNT_ID:oidc-provider/token.actions.githubusercontent.com"

echo "AWS account: $ACCOUNT_ID"
echo "AWS region:  $AWS_REGION"
echo "API source:  $CLASSROOM_CIDR"

if ! aws ecr describe-repositories \
  --repository-names "$ECR_REPOSITORY" \
  --region "$AWS_REGION" >/dev/null 2>&1; then
  aws ecr create-repository \
    --repository-name "$ECR_REPOSITORY" \
    --image-scanning-configuration scanOnPush=true \
    --region "$AWS_REGION" >/dev/null
fi

if ! aws logs describe-log-groups \
  --log-group-name-prefix "$LOG_GROUP" \
  --region "$AWS_REGION" \
  --query "logGroups[?logGroupName=='$LOG_GROUP'].logGroupName" \
  --output text | grep -qx "$LOG_GROUP"; then
  aws logs create-log-group \
    --log-group-name "$LOG_GROUP" \
    --region "$AWS_REGION"
fi

CLUSTER_STATUS="$(aws ecs describe-clusters \
  --clusters "$ECS_CLUSTER" \
  --query 'clusters[0].status' \
  --output text \
  --region "$AWS_REGION")"
if [[ "$CLUSTER_STATUS" != "ACTIVE" ]]; then
  aws ecs create-cluster \
    --cluster-name "$ECS_CLUSTER" \
    --region "$AWS_REGION" >/dev/null
fi

if ! aws iam list-open-id-connect-providers \
  --query 'OpenIDConnectProviderList[].Arn' \
  --output text | grep -q "$OIDC_PROVIDER_ARN"; then
  aws iam create-open-id-connect-provider \
    --url https://token.actions.githubusercontent.com \
    --client-id-list sts.amazonaws.com \
    --thumbprint-list 6938fd4d98bab03faadb97b34396831e3780aea1 >/dev/null
fi

if aws iam get-role --role-name "$DEPLOY_ROLE" >/dev/null 2>&1; then
  aws iam update-assume-role-policy \
    --role-name "$DEPLOY_ROLE" \
    --policy-document "file://$ROOT_DIR/iam/github-actions-trust-policy.json"
else
  aws iam create-role \
    --role-name "$DEPLOY_ROLE" \
    --assume-role-policy-document "file://$ROOT_DIR/iam/github-actions-trust-policy.json" \
    --description "Lesson 11 GitHub Actions deployment role" >/dev/null
fi

aws iam put-role-policy \
  --role-name "$DEPLOY_ROLE" \
  --policy-name GitHubActionsDevOpsDemoDeployPolicy \
  --policy-document "file://$ROOT_DIR/iam/github-actions-deploy-policy.json"

ROLE_ARN="$(aws iam get-role \
  --role-name "$DEPLOY_ROLE" \
  --query 'Role.Arn' \
  --output text)"

if gh api \
  "repos/$GITHUB_REPOSITORY/actions/variables/AWS_ROLE_ARN" >/dev/null 2>&1; then
  gh api \
    --method PATCH \
    "repos/$GITHUB_REPOSITORY/actions/variables/AWS_ROLE_ARN" \
    -f name=AWS_ROLE_ARN \
    -f value="$ROLE_ARN" >/dev/null
else
  gh api \
    --method POST \
    "repos/$GITHUB_REPOSITORY/actions/variables" \
    -f name=AWS_ROLE_ARN \
    -f value="$ROLE_ARN" >/dev/null
fi

if ! aws iam get-role --role-name ecsTaskExecutionRole >/dev/null 2>&1; then
  echo "Missing ecsTaskExecutionRole. Create the ECS task execution role first." >&2
  exit 1
fi

VPC_ID="$(aws ec2 describe-vpcs \
  --filters Name=is-default,Values=true \
  --query 'Vpcs[0].VpcId' \
  --output text \
  --region "$AWS_REGION")"

SG_ID="$(aws ec2 describe-security-groups \
  --filters \
    "Name=group-name,Values=$SECURITY_GROUP_NAME" \
    "Name=vpc-id,Values=$VPC_ID" \
  --query 'SecurityGroups[0].GroupId' \
  --output text \
  --region "$AWS_REGION")"

if [[ "$SG_ID" == "None" ]]; then
  SG_ID="$(aws ec2 create-security-group \
    --group-name "$SECURITY_GROUP_NAME" \
    --description "Lesson 11 API access" \
    --vpc-id "$VPC_ID" \
    --query GroupId \
    --output text \
    --region "$AWS_REGION")"
fi

OLD_RULE_IDS="$(aws ec2 describe-security-group-rules \
  --filters "Name=group-id,Values=$SG_ID" \
  --query "SecurityGroupRules[?IsEgress==\`false\` && FromPort==\`5000\` && ToPort==\`5000\` && CidrIpv4!=\`$CLASSROOM_CIDR\`].SecurityGroupRuleId" \
  --output text \
  --region "$AWS_REGION")"

if [[ -n "$OLD_RULE_IDS" && "$OLD_RULE_IDS" != "None" ]]; then
  read -r -a old_rule_ids <<< "$OLD_RULE_IDS"
  aws ec2 revoke-security-group-ingress \
    --group-id "$SG_ID" \
    --security-group-rule-ids "${old_rule_ids[@]}" \
    --region "$AWS_REGION"
fi

if ! aws ec2 describe-security-groups \
  --group-ids "$SG_ID" \
  --query 'SecurityGroups[0].IpPermissions[?FromPort==`5000`].IpRanges[].CidrIp' \
  --output text \
  --region "$AWS_REGION" | tr '\t' '\n' | grep -qx "$CLASSROOM_CIDR"; then
  aws ec2 authorize-security-group-ingress \
    --group-id "$SG_ID" \
    --protocol tcp \
    --port 5000 \
    --cidr "$CLASSROOM_CIDR" \
    --region "$AWS_REGION"
fi

aws ecr get-login-password --region "$AWS_REGION" |
  docker login --username AWS --password-stdin "$ECR_REGISTRY"

docker buildx build \
  --platform linux/amd64 \
  --tag "$BOOTSTRAP_IMAGE" \
  --push \
  "$ROOT_DIR"

TASK_DEFINITION_ARN="$(aws ecs register-task-definition \
  --cli-input-json "file://$ROOT_DIR/ecs-task-definition.json" \
  --query 'taskDefinition.taskDefinitionArn' \
  --output text \
  --region "$AWS_REGION")"

SUBNETS="$(aws ec2 describe-subnets \
  --filters "Name=vpc-id,Values=$VPC_ID" \
  --query 'join(`,`, Subnets[].SubnetId)' \
  --output text \
  --region "$AWS_REGION")"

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
    --task-definition "$TASK_DEFINITION_ARN" \
    --desired-count 1 \
    --force-new-deployment \
    --region "$AWS_REGION" >/dev/null
else
  aws ecs create-service \
    --cluster "$ECS_CLUSTER" \
    --service-name "$ECS_SERVICE" \
    --task-definition "$TASK_DEFINITION_ARN" \
    --desired-count 1 \
    --launch-type FARGATE \
    --network-configuration \
      "awsvpcConfiguration={subnets=[$SUBNETS],securityGroups=[$SG_ID],assignPublicIp=ENABLED}" \
    --region "$AWS_REGION" >/dev/null
fi

aws ecs wait services-stable \
  --cluster "$ECS_CLUSTER" \
  --services "$ECS_SERVICE" \
  --region "$AWS_REGION"

echo
echo "Lesson 11 AWS baseline is ready."
echo "GitHub variable AWS_ROLE_ARN: $ROLE_ARN"
echo "ECS cluster: $ECS_CLUSTER"
echo "ECS service: $ECS_SERVICE"
echo "Security Group: $SG_ID"
echo "Run scripts/check-deployment.sh to test the endpoint."
