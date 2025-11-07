---
title: "Task Definitions"
date: 2025-01-15
weight: 20
---

## Creating ECS Task Definitions

A task definition is like a blueprint for your application. It's similar to a Kubernetes Pod specification.

### Create a Task Definition

First, let's create a task definition JSON file. We'll use the same demo app from the ECR module.

Create `task-definition.json`:

```json
{
  "family": "ecr-demo-task",
  "networkMode": "awsvpc",
  "requiresCompatibilities": ["FARGATE"],
  "cpu": "256",
  "memory": "512",
  "executionRoleArn": "arn:aws:iam::${AWS_ACCOUNT_ID}:role/ecsTaskExecutionRole",
  "containerDefinitions": [
    {
      "name": "ecr-demo",
      "image": "${ECR_REPOSITORY_URI}:latest",
      "portMappings": [
        {
          "containerPort": 3000,
          "protocol": "tcp"
        }
      ],
      "essential": true,
      "logConfiguration": {
        "logDriver": "awslogs",
        "options": {
          "awslogs-group": "/ecs/ecr-demo-task",
          "awslogs-region": "${AWS_REGION}",
          "awslogs-stream-prefix": "ecs"
        }
      },
      "healthCheck": {
        "command": ["CMD-SHELL", "curl -f http://localhost:3000/health || exit 1"],
        "interval": 30,
        "timeout": 5,
        "retries": 3,
        "startPeriod": 10
      }
    }
  ]
}
```

### Understanding Task Definition Components

**family**: Name for your task definition. Revisions are created automatically.

**networkMode**: `awsvpc` gives each task its own ENI (required for Fargate).

**requiresCompatibilities**: Specifies Fargate or EC2 launch type.

**cpu/memory**: Task-level resources (in CPU units and MiB).

**executionRoleArn**: IAM role for pulling images and writing logs.

**containerDefinitions**: Array of container specifications (like Kubernetes containers in a Pod).

### Create IAM Execution Role

ECS needs permissions to pull ECR images and write CloudWatch logs:

```bash
aws iam create-role \
    --role-name ecsTaskExecutionRole \
    --assume-role-policy-document '{
      "Version": "2012-10-17",
      "Statement": [
        {
          "Effect": "Allow",
          "Principal": {
            "Service": "ecs-tasks.amazonaws.com"
          },
          "Action": "sts:AssumeRole"
        }
      ]
    }'

aws iam attach-role-policy \
    --role-name ecsTaskExecutionRole \
    --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy
```

### Create CloudWatch Log Group

```bash
aws logs create-log-group \
    --log-group-name /ecs/ecr-demo-task \
    --region ${AWS_REGION}
```

### Register the Task Definition

First, substitute environment variables:

```bash
export AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

envsubst < task-definition.json > task-definition-resolved.json
```

Register the task definition:

```bash
aws ecs register-task-definition \
    --cli-input-json file://task-definition-resolved.json \
    --region ${AWS_REGION}
```

### List Task Definitions

```bash
aws ecs list-task-definitions --region ${AWS_REGION}
```

### Describe Task Definition

```bash
aws ecs describe-task-definition \
    --task-definition ecr-demo-task \
    --region ${AWS_REGION}
```

### Task Definition vs Kubernetes Pod

Here's a comparison:

| ECS Task Definition | Kubernetes Pod |
|---------------------|----------------|
| `family` | Pod name/template |
| `containerDefinitions` | `spec.containers` |
| `cpu` / `memory` | `resources.limits` |
| `executionRoleArn` | ServiceAccount |
| `logConfiguration` | Log driver config |
| `healthCheck` | livenessProbe |

### Update Task Definition

To update a task definition, register a new revision:

```bash
# Modify task-definition.json, then:
aws ecs register-task-definition \
    --cli-input-json file://task-definition-resolved.json \
    --region ${AWS_REGION}
```

Each registration creates a new revision (e.g., `ecr-demo-task:1`, `ecr-demo-task:2`).

{{% notice tip %}}
Task definitions are immutable. Each change creates a new revision, making rollbacks easy!
{{% /notice %}}
