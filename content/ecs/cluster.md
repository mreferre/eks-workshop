---
title: "Create ECS Cluster"
date: 2025-01-15
weight: 10
---

## Creating an ECS Cluster

Let's create an ECS cluster using AWS Fargate, which eliminates the need to manage EC2 instances.

### Create a Fargate Cluster

```bash
aws ecs create-cluster \
    --cluster-name eks-workshop-ecs-cluster \
    --region ${AWS_REGION}
```

The response will show your new cluster:

```json
{
    "cluster": {
        "clusterArn": "arn:aws:ecs:us-west-2:123456789012:cluster/eks-workshop-ecs-cluster",
        "clusterName": "eks-workshop-ecs-cluster",
        "status": "ACTIVE",
        "registeredContainerInstancesCount": 0,
        "runningTasksCount": 0,
        "pendingTasksCount": 0,
        "activeServicesCount": 0
    }
}
```

### Verify Cluster Creation

```bash
aws ecs describe-clusters \
    --clusters eks-workshop-ecs-cluster \
    --region ${AWS_REGION}
```

### List All Clusters

```bash
aws ecs list-clusters --region ${AWS_REGION}
```

### Understanding Capacity Providers

ECS supports different capacity providers:

- **FARGATE**: Serverless compute
- **FARGATE_SPOT**: Fargate with Spot pricing (up to 70% savings)
- **EC2**: Self-managed EC2 instances

For Fargate clusters, capacity providers are automatically configured.

### Set Default Cluster

Export the cluster name for convenience:

```bash
export ECS_CLUSTER_NAME="eks-workshop-ecs-cluster"
```

### View Cluster in AWS Console

You can also view your cluster in the AWS Console:
1. Navigate to the ECS service
2. Select "Clusters" from the left menu
3. Click on "eks-workshop-ecs-cluster"

{{% notice info %}}
Unlike EKS, ECS clusters don't have a control plane cost. You only pay for the compute resources (Fargate tasks or EC2 instances) you use.
{{% /notice %}}

### Cluster Networking

When using Fargate, your tasks run in AWS-managed VPC networking with:
- Each task gets its own elastic network interface (ENI)
- Tasks can be assigned public or private IP addresses
- Security groups control task-level network access

We'll configure networking when we create our first service in the next section.
