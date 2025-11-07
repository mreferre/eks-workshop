#!/bin/bash

# Exit on error
set -e

CLUSTER_NAME="${ECS_CLUSTER_NAME:-eks-workshop-ecs-cluster}"
SERVICE_NAME="ecr-demo-service"

echo "Starting cleanup of ECS resources..."

# Delete service
echo "Scaling down and deleting service..."
aws ecs update-service \
    --cluster ${CLUSTER_NAME} \
    --service ${SERVICE_NAME} \
    --desired-count 0 \
    --region ${AWS_REGION} 2>/dev/null || echo "Service not found or already deleted"

aws ecs delete-service \
    --cluster ${CLUSTER_NAME} \
    --service ${SERVICE_NAME} \
    --region ${AWS_REGION} 2>/dev/null || echo "Service not found or already deleted"

echo "Waiting for service to be inactive..."
aws ecs wait services-inactive \
    --cluster ${CLUSTER_NAME} \
    --services ${SERVICE_NAME} \
    --region ${AWS_REGION} 2>/dev/null || echo "Service already inactive"

# Delete ALB if exists
if [ ! -z "${ALB_ARN}" ]; then
    echo "Deleting Application Load Balancer..."
    LISTENER_ARN=$(aws elbv2 describe-listeners \
        --load-balancer-arn ${ALB_ARN} \
        --query 'Listeners[0].ListenerArn' \
        --output text \
        --region ${AWS_REGION} 2>/dev/null || echo "None")

    if [ "${LISTENER_ARN}" != "None" ]; then
        aws elbv2 delete-listener \
            --listener-arn ${LISTENER_ARN} \
            --region ${AWS_REGION}
    fi

    aws elbv2 delete-load-balancer \
        --load-balancer-arn ${ALB_ARN} \
        --region ${AWS_REGION}

    echo "Waiting for ALB to be deleted..."
    aws elbv2 wait load-balancer-deleted \
        --load-balancer-arns ${ALB_ARN} \
        --region ${AWS_REGION}

    if [ ! -z "${TARGET_GROUP_ARN}" ]; then
        aws elbv2 delete-target-group \
            --target-group-arn ${TARGET_GROUP_ARN} \
            --region ${AWS_REGION}
    fi
fi

# Deregister task definitions
echo "Deregistering task definitions..."
for TASK_DEF in $(aws ecs list-task-definitions \
    --family-prefix ecr-demo-task \
    --status ACTIVE \
    --query 'taskDefinitionArns[]' \
    --output text \
    --region ${AWS_REGION}); do
    echo "Deregistering ${TASK_DEF}..."
    aws ecs deregister-task-definition \
        --task-definition ${TASK_DEF} \
        --region ${AWS_REGION}
done

# Delete cluster
echo "Deleting ECS cluster..."
aws ecs delete-cluster \
    --cluster ${CLUSTER_NAME} \
    --region ${AWS_REGION}

# Delete CloudWatch log group
echo "Deleting CloudWatch log group..."
aws logs delete-log-group \
    --log-group-name /ecs/ecr-demo-task \
    --region ${AWS_REGION} 2>/dev/null || echo "Log group not found"

# Delete security group
echo "Waiting for ENIs to be released..."
sleep 30

VPC_ID=$(aws ec2 describe-vpcs \
    --filters "Name=isDefault,Values=true" \
    --query 'Vpcs[0].VpcId' \
    --output text \
    --region ${AWS_REGION})

SG_ID=$(aws ec2 describe-security-groups \
    --filters "Name=group-name,Values=ecs-demo-sg" "Name=vpc-id,Values=${VPC_ID}" \
    --query 'SecurityGroups[0].GroupId' \
    --output text \
    --region ${AWS_REGION} 2>/dev/null || echo "None")

if [ "${SG_ID}" != "None" ]; then
    echo "Deleting security group..."
    aws ec2 delete-security-group \
        --group-id ${SG_ID} \
        --region ${AWS_REGION} 2>/dev/null || echo "Security group still in use, delete manually later"
fi

echo "Cleanup complete!"
