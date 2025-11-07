---
title: "ECS + ECR Integration"
date: 2025-01-15
weight: 45
---

## Integrating ECS with ECR

Amazon ECS and ECR are designed to work seamlessly together. Let's explore how they integrate and best practices.

### Automatic ECR Authentication

ECS automatically authenticates with ECR when:
- Tasks are in the same AWS account
- Task execution role has ECR permissions
- Using the `AmazonECSTaskExecutionRolePolicy` managed policy

No image pull secrets needed (unlike Kubernetes with non-AWS registries)!

### Task Definition with ECR Image

```json
{
  "containerDefinitions": [
    {
      "name": "my-app",
      "image": "123456789012.dkr.ecr.us-west-2.amazonaws.com/my-repo:v1.0.0",
      "essential": true
    }
  ]
}
```

### Cross-Account ECR Access

To pull images from ECR in a different AWS account:

**In the ECR account**, set repository policy:

```bash
aws ecr set-repository-policy \
    --repository-name my-app \
    --policy-text '{
      "Version": "2012-10-17",
      "Statement": [
        {
          "Sid": "AllowCrossAccountPull",
          "Effect": "Allow",
          "Principal": {
            "AWS": "arn:aws:iam::ACCOUNT-B:root"
          },
          "Action": [
            "ecr:GetDownloadUrlForLayer",
            "ecr:BatchGetImage",
            "ecr:BatchCheckLayerAvailability"
          ]
        }
      ]
    }' \
    --region ${AWS_REGION}
```

**In the ECS account**, ensure task execution role can authenticate:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ecr:GetAuthorizationToken"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "ecr:BatchGetImage",
        "ecr:GetDownloadUrlForLayer"
      ],
      "Resource": "arn:aws:ecr:us-west-2:ACCOUNT-A:repository/my-app"
    }
  ]
}
```

### CI/CD Pipeline: Build, Push, Deploy

Complete workflow using ECR and ECS:

```bash
#!/bin/bash
set -e

# 1. Build Docker image
echo "Building Docker image..."
docker build -t my-app:${GIT_COMMIT} .

# 2. Tag for ECR
ECR_URI="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/my-app"
docker tag my-app:${GIT_COMMIT} ${ECR_URI}:${GIT_COMMIT}
docker tag my-app:${GIT_COMMIT} ${ECR_URI}:latest

# 3. Authenticate with ECR
aws ecr get-login-password --region ${AWS_REGION} | \
    docker login --username AWS --password-stdin ${ECR_URI%/*}

# 4. Push to ECR
echo "Pushing to ECR..."
docker push ${ECR_URI}:${GIT_COMMIT}
docker push ${ECR_URI}:latest

# 5. Update task definition
echo "Updating task definition..."
TASK_DEF=$(aws ecs describe-task-definition \
    --task-definition my-app-task \
    --query 'taskDefinition' \
    --region ${AWS_REGION})

NEW_TASK_DEF=$(echo ${TASK_DEF} | jq --arg IMAGE "${ECR_URI}:${GIT_COMMIT}" \
    '.containerDefinitions[0].image = $IMAGE |
     del(.taskDefinitionArn, .revision, .status, .requiresAttributes, .compatibilities, .registeredAt, .registeredBy)')

aws ecs register-task-definition \
    --cli-input-json "${NEW_TASK_DEF}" \
    --region ${AWS_REGION}

# 6. Update ECS service
echo "Deploying to ECS..."
aws ecs update-service \
    --cluster my-cluster \
    --service my-service \
    --task-definition my-app-task \
    --force-new-deployment \
    --region ${AWS_REGION}

echo "Deployment initiated!"
```

### Image Scanning Integration

ECR vulnerability scanning integrates with ECS:

```bash
# Enable scan on push
aws ecr put-image-scanning-configuration \
    --repository-name my-app \
    --image-scanning-configuration scanOnPush=true \
    --region ${AWS_REGION}

# Get scan results
aws ecr describe-image-scan-findings \
    --repository-name my-app \
    --image-id imageTag=v1.0.0 \
    --region ${AWS_REGION}
```

Block deployment of vulnerable images in your CI/CD:

```bash
# Check for critical vulnerabilities
CRITICAL_COUNT=$(aws ecr describe-image-scan-findings \
    --repository-name my-app \
    --image-id imageTag=${GIT_COMMIT} \
    --query 'imageScanFindings.findingSeverityCounts.CRITICAL' \
    --output text \
    --region ${AWS_REGION})

if [ "${CRITICAL_COUNT}" != "None" ] && [ ${CRITICAL_COUNT} -gt 0 ]; then
    echo "❌ Found ${CRITICAL_COUNT} critical vulnerabilities!"
    exit 1
fi
```

### Best Practices

**Tagging Strategy**:
- Use semantic versioning: `v1.2.3`
- Include git commit: `${GIT_COMMIT_SHA}`
- Environment tags: `prod`, `staging`, `dev`
- Always maintain a `latest` tag for development

**Lifecycle Policies**:
- Keep production tags indefinitely
- Expire development tags after 14 days
- Remove untagged images after 7 days
- Maintain last 10 images per version prefix

**Security**:
- Enable image scanning
- Use VPC endpoints for ECR to avoid internet egress
- Implement least-privilege IAM policies
- Use separate repositories for different environments

**Performance**:
- Use image caching layers effectively
- Keep images small (multi-stage builds)
- Pull images from ECR in same region as ECS
- Use ECR replication for multi-region deployments

### ECR Replication for Multi-Region ECS

```bash
# Enable cross-region replication
aws ecr put-replication-configuration \
    --replication-configuration '{
      "rules": [
        {
          "destinations": [
            {
              "region": "us-east-1",
              "registryId": "'${AWS_ACCOUNT_ID}'"
            },
            {
              "region": "eu-west-1",
              "registryId": "'${AWS_ACCOUNT_ID}'"
            }
          ]
        }
      ]
    }' \
    --region ${AWS_REGION}
```

Now images are automatically replicated to multiple regions for global ECS deployments!

### Comparing with EKS

| Feature | ECS + ECR | EKS + ECR |
|---------|-----------|-----------|
| **Authentication** | Automatic via IAM | Automatic via IAM |
| **Secrets** | No pull secrets needed | No pull secrets needed |
| **Cross-account** | Repository policy | Repository policy |
| **Image scanning** | Built-in | Built-in |
| **Performance** | Same-region optimal | Same-region optimal |

Both ECS and EKS integrate seamlessly with ECR, making it the natural choice for AWS container workloads!

{{% notice tip %}}
Use ECR's image immutability feature to prevent production tags from being overwritten: `aws ecr put-image-tag-mutability --repository-name my-app --image-tag-mutability IMMUTABLE`
{{% /notice %}}
