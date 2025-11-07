---
title: "Fargate Deep Dive"
date: 2025-01-15
weight: 40
---

## AWS Fargate with ECS

AWS Fargate is a serverless compute engine for containers. You don't need to provision or manage servers.

### Fargate Benefits

**No Server Management**: AWS manages the infrastructure
**Right-Sized Compute**: Pay only for the resources your tasks use
**Security**: Task-level isolation
**Seamless Scaling**: Scale without capacity planning

### Fargate Task Sizing

Fargate supports specific CPU and memory combinations:

| CPU (vCPU) | Memory (GB) |
|------------|-------------|
| 0.25 | 0.5, 1, 2 |
| 0.5 | 1, 2, 3, 4 |
| 1 | 2, 3, 4, 5, 6, 7, 8 |
| 2 | 4 to 16 (1 GB increments) |
| 4 | 8 to 30 (1 GB increments) |
| 8 | 16 to 60 (4 GB increments) |
| 16 | 32 to 120 (8 GB increments) |

### Update Task Definition for Different Size

Create a larger task definition:

```json
{
  "family": "ecr-demo-task",
  "networkMode": "awsvpc",
  "requiresCompatibilities": ["FARGATE"],
  "cpu": "512",
  "memory": "1024",
  "executionRoleArn": "arn:aws:iam::${AWS_ACCOUNT_ID}:role/ecsTaskExecutionRole",
  "containerDefinitions": [
    {
      "name": "ecr-demo",
      "image": "${ECR_REPOSITORY_URI}:latest",
      "cpu": 512,
      "memory": 1024,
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
      }
    }
  ]
}
```

### Fargate Spot

Save up to 70% with Fargate Spot for fault-tolerant workloads:

```bash
aws ecs put-cluster-capacity-providers \
    --cluster ${ECS_CLUSTER_NAME} \
    --capacity-providers FARGATE FARGATE_SPOT \
    --default-capacity-provider-strategy \
        capacityProvider=FARGATE,weight=1,base=1 \
        capacityProvider=FARGATE_SPOT,weight=4 \
    --region ${AWS_REGION}
```

This configuration:
- Runs 1 task on FARGATE (base)
- Distributes 80% of additional tasks to FARGATE_SPOT
- Distributes 20% of additional tasks to FARGATE

### Run Task on Fargate Spot

Update service to use capacity provider strategy:

```bash
aws ecs update-service \
    --cluster ${ECS_CLUSTER_NAME} \
    --service ecr-demo-service \
    --capacity-provider-strategy \
        capacityProvider=FARGATE_SPOT,weight=1 \
    --region ${AWS_REGION}
```

### Fargate Platform Versions

Fargate has platform versions for features and patches:

```bash
aws ecs describe-services \
    --cluster ${ECS_CLUSTER_NAME} \
    --services ecr-demo-service \
    --query 'services[0].platformVersion' \
    --output text \
    --region ${AWS_REGION}
```

Use `LATEST` for automatic updates or pin to specific version:

```bash
aws ecs update-service \
    --cluster ${ECS_CLUSTER_NAME} \
    --service ecr-demo-service \
    --platform-version 1.4.0 \
    --region ${AWS_REGION}
```

### Fargate vs EC2 Launch Type

| Feature | Fargate | EC2 |
|---------|---------|-----|
| **Management** | Serverless | Manage instances |
| **Pricing** | Per-task | Per-instance |
| **Flexibility** | Fixed sizes | Any size |
| **Scaling** | Instant | Instance launch time |
| **Security** | Task isolation | Shared host |
| **Use Case** | Variable workloads | Sustained workloads |

### Monitoring Fargate Tasks

View task metrics:

```bash
aws cloudwatch get-metric-statistics \
    --namespace ECS/ContainerInsights \
    --metric-name CpuUtilized \
    --dimensions Name=ClusterName,Value=${ECS_CLUSTER_NAME} Name=ServiceName,Value=ecr-demo-service \
    --start-time $(date -u -d '30 minutes ago' +%Y-%m-%dT%H:%M:%S) \
    --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
    --period 300 \
    --statistics Average \
    --region ${AWS_REGION}
```

### Enable Container Insights

```bash
aws ecs update-cluster-settings \
    --cluster ${ECS_CLUSTER_NAME} \
    --settings name=containerInsights,value=enabled \
    --region ${AWS_REGION}
```

### Fargate Ephemeral Storage

Fargate provides 20 GB ephemeral storage by default. You can increase to 200 GB:

```json
{
  "family": "ecr-demo-task",
  "ephemeralStorage": {
    "sizeInGiB": 100
  },
  ...
}
```

{{% notice info %}}
Fargate is similar to Kubernetes "serverless" solutions like AWS Fargate for EKS, Google Cloud Run for GKE, or Azure Container Instances for AKS.
{{% /notice %}}

{{% notice tip %}}
Use Fargate Spot for batch jobs, dev/test environments, or any fault-tolerant workload to save costs!
{{% /notice %}}
