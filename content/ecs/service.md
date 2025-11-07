---
title: "Deploy ECS Service"
date: 2025-01-15
weight: 30
---

## Creating and Deploying an ECS Service

An ECS Service maintains a specified number of task instances and provides load balancing (similar to a Kubernetes Deployment + Service).

### Get VPC and Subnet Information

First, we need networking information for Fargate tasks:

```bash
# Get default VPC
export VPC_ID=$(aws ec2 describe-vpcs \
    --filters "Name=isDefault,Values=true" \
    --query 'Vpcs[0].VpcId' \
    --output text \
    --region ${AWS_REGION})

# Get public subnets
export SUBNET_IDS=$(aws ec2 describe-subnets \
    --filters "Name=vpc-id,Values=${VPC_ID}" \
    --query 'Subnets[?MapPublicIpOnLaunch==`true`].SubnetId' \
    --output text \
    --region ${AWS_REGION})

echo "VPC ID: ${VPC_ID}"
echo "Subnet IDs: ${SUBNET_IDS}"
```

### Create a Security Group

```bash
export SECURITY_GROUP_ID=$(aws ec2 create-security-group \
    --group-name ecs-demo-sg \
    --description "Security group for ECS demo tasks" \
    --vpc-id ${VPC_ID} \
    --region ${AWS_REGION} \
    --query 'GroupId' \
    --output text)

# Allow inbound traffic on port 3000
aws ec2 authorize-security-group-ingress \
    --group-id ${SECURITY_GROUP_ID} \
    --protocol tcp \
    --port 3000 \
    --cidr 0.0.0.0/0 \
    --region ${AWS_REGION}

echo "Security Group ID: ${SECURITY_GROUP_ID}"
```

### Create the ECS Service

```bash
aws ecs create-service \
    --cluster ${ECS_CLUSTER_NAME} \
    --service-name ecr-demo-service \
    --task-definition ecr-demo-task \
    --desired-count 3 \
    --launch-type FARGATE \
    --network-configuration "awsvpcConfiguration={
        subnets=[${SUBNET_IDS// /,}],
        securityGroups=[${SECURITY_GROUP_ID}],
        assignPublicIp=ENABLED
    }" \
    --region ${AWS_REGION}
```

### Understanding Service Parameters

**desired-count**: Number of tasks to run (like Kubernetes replicas)

**launch-type**: FARGATE or EC2

**network-configuration**: VPC settings for awsvpc network mode

**assignPublicIp**: ENABLED for tasks in public subnets

### Verify Service Status

```bash
aws ecs describe-services \
    --cluster ${ECS_CLUSTER_NAME} \
    --services ecr-demo-service \
    --region ${AWS_REGION}
```

### List Running Tasks

```bash
aws ecs list-tasks \
    --cluster ${ECS_CLUSTER_NAME} \
    --service-name ecr-demo-service \
    --region ${AWS_REGION}
```

Get task details:

```bash
TASK_ARN=$(aws ecs list-tasks \
    --cluster ${ECS_CLUSTER_NAME} \
    --service-name ecr-demo-service \
    --query 'taskArns[0]' \
    --output text \
    --region ${AWS_REGION})

aws ecs describe-tasks \
    --cluster ${ECS_CLUSTER_NAME} \
    --tasks ${TASK_ARN} \
    --region ${AWS_REGION}
```

### Get Task Public IP

```bash
# Get ENI ID from task
ENI_ID=$(aws ecs describe-tasks \
    --cluster ${ECS_CLUSTER_NAME} \
    --tasks ${TASK_ARN} \
    --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' \
    --output text \
    --region ${AWS_REGION})

# Get public IP from ENI
PUBLIC_IP=$(aws ec2 describe-network-interfaces \
    --network-interface-ids ${ENI_ID} \
    --query 'NetworkInterfaces[0].Association.PublicIp' \
    --output text \
    --region ${AWS_REGION})

echo "Task Public IP: ${PUBLIC_IP}"
```

### Test the Application

```bash
curl http://${PUBLIC_IP}:3000
```

You should see:

```json
{
  "message": "Hello from ECR Workshop!",
  "timestamp": "2025-01-15T10:30:45.123Z",
  "hostname": "ip-10-0-1-123.ec2.internal",
  "version": "1.0.0"
}
```

### Update the Service

To change the number of running tasks:

```bash
aws ecs update-service \
    --cluster ${ECS_CLUSTER_NAME} \
    --service ecr-demo-service \
    --desired-count 5 \
    --region ${AWS_REGION}
```

To deploy a new task definition revision:

```bash
aws ecs update-service \
    --cluster ${ECS_CLUSTER_NAME} \
    --service ecr-demo-service \
    --task-definition ecr-demo-task:2 \
    --region ${AWS_REGION}
```

### View Service Events

```bash
aws ecs describe-services \
    --cluster ${ECS_CLUSTER_NAME} \
    --services ecr-demo-service \
    --query 'services[0].events[:5]' \
    --region ${AWS_REGION}
```

### ECS Service vs Kubernetes

| ECS Service | Kubernetes |
|-------------|-----------|
| Desired count | Deployment replicas |
| Task definition | Pod template |
| Service discovery | Service + DNS |
| Rolling updates | Rolling update strategy |
| Auto scaling | HPA (Horizontal Pod Autoscaler) |

{{% notice tip %}}
ECS Services automatically replace failed tasks, similar to Kubernetes Deployment self-healing.
{{% /notice %}}

{{% notice info %}}
For production workloads, consider adding an Application Load Balancer to distribute traffic across tasks. We'll cover this in the next section.
{{% /notice %}}
