---
title: "Cleanup ECS Resources"
date: 2025-01-15
weight: 50
---

## Cleaning Up ECS Resources

Let's remove all the ECS resources we created in this module.

### Delete ECS Service

First, scale down the service:

```bash
aws ecs update-service \
    --cluster ${ECS_CLUSTER_NAME} \
    --service ecr-demo-service \
    --desired-count 0 \
    --region ${AWS_REGION}
```

Wait for tasks to stop:

```bash
aws ecs wait services-stable \
    --cluster ${ECS_CLUSTER_NAME} \
    --services ecr-demo-service \
    --region ${AWS_REGION}
```

Delete the service:

```bash
aws ecs delete-service \
    --cluster ${ECS_CLUSTER_NAME} \
    --service ecr-demo-service \
    --region ${AWS_REGION}
```

Wait for deletion:

```bash
aws ecs wait services-inactive \
    --cluster ${ECS_CLUSTER_NAME} \
    --services ecr-demo-service \
    --region ${AWS_REGION}
```

### Delete Application Load Balancer

Delete the listener:

```bash
LISTENER_ARN=$(aws elbv2 describe-listeners \
    --load-balancer-arn ${ALB_ARN} \
    --query 'Listeners[0].ListenerArn' \
    --output text \
    --region ${AWS_REGION})

aws elbv2 delete-listener \
    --listener-arn ${LISTENER_ARN} \
    --region ${AWS_REGION}
```

Delete the load balancer:

```bash
aws elbv2 delete-load-balancer \
    --load-balancer-arn ${ALB_ARN} \
    --region ${AWS_REGION}
```

Wait for ALB deletion:

```bash
aws elbv2 wait load-balancer-deleted \
    --load-balancer-arns ${ALB_ARN} \
    --region ${AWS_REGION}
```

Delete the target group:

```bash
aws elbv2 delete-target-group \
    --target-group-arn ${TARGET_GROUP_ARN} \
    --region ${AWS_REGION}
```

### Deregister Task Definitions

Task definitions can't be deleted but can be deregistered:

```bash
# List all revisions
aws ecs list-task-definitions \
    --family-prefix ecr-demo-task \
    --region ${AWS_REGION}

# Deregister each revision
for REVISION in $(aws ecs list-task-definitions \
    --family-prefix ecr-demo-task \
    --query 'taskDefinitionArns[]' \
    --output text \
    --region ${AWS_REGION}); do
  aws ecs deregister-task-definition \
    --task-definition ${REVISION} \
    --region ${AWS_REGION}
done
```

### Delete ECS Cluster

```bash
aws ecs delete-cluster \
    --cluster ${ECS_CLUSTER_NAME} \
    --region ${AWS_REGION}
```

### Delete CloudWatch Log Group

```bash
aws logs delete-log-group \
    --log-group-name /ecs/ecr-demo-task \
    --region ${AWS_REGION}
```

### Delete Security Group

```bash
aws ec2 delete-security-group \
    --group-id ${SECURITY_GROUP_ID} \
    --region ${AWS_REGION}
```

If you get a dependency error, wait a few minutes for ENIs to be released.

### Delete IAM Role (Optional)

If you created the ecsTaskExecutionRole specifically for this workshop:

```bash
# Detach policies
aws iam detach-role-policy \
    --role-name ecsTaskExecutionRole \
    --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy

# Delete role
aws iam delete-role \
    --role-name ecsTaskExecutionRole
```

{{% notice warning %}}
Only delete the IAM role if you created it for this workshop and won't use it for other ECS tasks!
{{% /notice %}}

### Verify Cleanup

Verify cluster deletion:

```bash
aws ecs list-clusters --region ${AWS_REGION}
```

Verify task definitions are deregistered:

```bash
aws ecs list-task-definitions \
    --family-prefix ecr-demo-task \
    --status ACTIVE \
    --region ${AWS_REGION}
```

### Clean Up Environment Variables

```bash
unset ECS_CLUSTER_NAME
unset TARGET_GROUP_ARN
unset ALB_ARN
unset ALB_DNS
unset SECURITY_GROUP_ID
unset VPC_ID
unset SUBNET_IDS
```

### Complete Cleanup Script

For convenience, here's a complete cleanup script:

```bash
#!/bin/bash
set -e

echo "Cleaning up ECS resources..."

# Delete service
echo "Deleting ECS service..."
aws ecs update-service --cluster ${ECS_CLUSTER_NAME} --service ecr-demo-service --desired-count 0 --region ${AWS_REGION}
aws ecs delete-service --cluster ${ECS_CLUSTER_NAME} --service ecr-demo-service --region ${AWS_REGION}
aws ecs wait services-inactive --cluster ${ECS_CLUSTER_NAME} --services ecr-demo-service --region ${AWS_REGION}

# Delete ALB
if [ ! -z "${ALB_ARN}" ]; then
  echo "Deleting ALB..."
  LISTENER_ARN=$(aws elbv2 describe-listeners --load-balancer-arn ${ALB_ARN} --query 'Listeners[0].ListenerArn' --output text --region ${AWS_REGION})
  aws elbv2 delete-listener --listener-arn ${LISTENER_ARN} --region ${AWS_REGION}
  aws elbv2 delete-load-balancer --load-balancer-arn ${ALB_ARN} --region ${AWS_REGION}
  aws elbv2 wait load-balancer-deleted --load-balancer-arns ${ALB_ARN} --region ${AWS_REGION}
  aws elbv2 delete-target-group --target-group-arn ${TARGET_GROUP_ARN} --region ${AWS_REGION}
fi

# Delete cluster
echo "Deleting ECS cluster..."
aws ecs delete-cluster --cluster ${ECS_CLUSTER_NAME} --region ${AWS_REGION}

# Delete log group
echo "Deleting CloudWatch log group..."
aws logs delete-log-group --log-group-name /ecs/ecr-demo-task --region ${AWS_REGION}

# Delete security group
echo "Deleting security group..."
sleep 30  # Wait for ENIs to be released
aws ec2 delete-security-group --group-id ${SECURITY_GROUP_ID} --region ${AWS_REGION}

echo "Cleanup complete!"
```

{{% notice info %}}
The ECR repository and images are not deleted in this cleanup. Refer to the ECR module cleanup section if you want to remove those as well.
{{% /notice %}}
