---
title: "Create ECR Repository"
date: 2025-01-15
weight: 10
---

## Creating Your First ECR Repository

Let's create an ECR repository to store our container images.

### Create Repository Using AWS CLI

```bash
aws ecr create-repository \
    --repository-name eks-workshop-demo \
    --image-scanning-configuration scanOnPush=true \
    --region ${AWS_REGION}
```

This command creates a repository with:
- **scanOnPush**: Automatically scans images for vulnerabilities when pushed
- **Region**: Uses your configured AWS region

### Verify Repository Creation

```bash
aws ecr describe-repositories \
    --repository-names eks-workshop-demo \
    --region ${AWS_REGION}
```

You should see output similar to:

```json
{
    "repositories": [
        {
            "repositoryArn": "arn:aws:ecr:us-west-2:123456789012:repository/eks-workshop-demo",
            "registryId": "123456789012",
            "repositoryName": "eks-workshop-demo",
            "repositoryUri": "123456789012.dkr.ecr.us-west-2.amazonaws.com/eks-workshop-demo",
            "createdAt": 1642176000.0,
            "imageTagMutability": "MUTABLE",
            "imageScanningConfiguration": {
                "scanOnPush": true
            }
        }
    ]
}
```

### Save Repository URI

Export the repository URI for use in subsequent steps:

```bash
export ECR_REPOSITORY_URI=$(aws ecr describe-repositories \
    --repository-names eks-workshop-demo \
    --region ${AWS_REGION} \
    --query 'repositories[0].repositoryUri' \
    --output text)

echo "ECR Repository URI: ${ECR_REPOSITORY_URI}"
```

{{% notice info %}}
The repository URI follows the format: `{account-id}.dkr.ecr.{region}.amazonaws.com/{repository-name}`
{{% /notice %}}
