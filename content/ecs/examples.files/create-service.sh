#!/bin/bash

# Exit on error
set -e

# Configuration
CLUSTER_NAME="${ECS_CLUSTER_NAME:-eks-workshop-ecs-cluster}"
SERVICE_NAME="ecr-demo-service"
TASK_DEFINITION="ecr-demo-task"
DESIRED_COUNT=3

echo "Creating ECS service..."
echo "Cluster: ${CLUSTER_NAME}"
echo "Service: ${SERVICE_NAME}"
echo "Task Definition: ${TASK_DEFINITION}"
echo "Desired Count: ${DESIRED_COUNT}"

# Get VPC and subnet information
VPC_ID=$(aws ec2 describe-vpcs \
    --filters "Name=isDefault,Values=true" \
    --query 'Vpcs[0].VpcId' \
    --output text \
    --region ${AWS_REGION})

SUBNET_IDS=$(aws ec2 describe-subnets \
    --filters "Name=vpc-id,Values=${VPC_ID}" \
    --query 'Subnets[?MapPublicIpOnLaunch==`true`].SubnetId' \
    --output text \
    --region ${AWS_REGION})

# Convert space-separated to comma-separated
SUBNET_IDS_CSV=$(echo ${SUBNET_IDS} | tr ' ' ',')

echo "VPC ID: ${VPC_ID}"
echo "Subnets: ${SUBNET_IDS_CSV}"

# Create security group if it doesn't exist
SG_ID=$(aws ec2 describe-security-groups \
    --filters "Name=group-name,Values=ecs-demo-sg" "Name=vpc-id,Values=${VPC_ID}" \
    --query 'SecurityGroups[0].GroupId' \
    --output text \
    --region ${AWS_REGION} 2>/dev/null || echo "None")

if [ "${SG_ID}" = "None" ]; then
    echo "Creating security group..."
    SG_ID=$(aws ec2 create-security-group \
        --group-name ecs-demo-sg \
        --description "Security group for ECS demo tasks" \
        --vpc-id ${VPC_ID} \
        --region ${AWS_REGION} \
        --query 'GroupId' \
        --output text)

    # Allow inbound traffic
    aws ec2 authorize-security-group-ingress \
        --group-id ${SG_ID} \
        --protocol tcp \
        --port 3000 \
        --cidr 0.0.0.0/0 \
        --region ${AWS_REGION}
fi

echo "Security Group ID: ${SG_ID}"

# Create service
aws ecs create-service \
    --cluster ${CLUSTER_NAME} \
    --service-name ${SERVICE_NAME} \
    --task-definition ${TASK_DEFINITION} \
    --desired-count ${DESIRED_COUNT} \
    --launch-type FARGATE \
    --network-configuration "awsvpcConfiguration={subnets=[${SUBNET_IDS_CSV}],securityGroups=[${SG_ID}],assignPublicIp=ENABLED}" \
    --region ${AWS_REGION}

echo "Service created successfully!"
echo "Waiting for service to become stable..."

aws ecs wait services-stable \
    --cluster ${CLUSTER_NAME} \
    --services ${SERVICE_NAME} \
    --region ${AWS_REGION}

echo "Service is stable and running!"
