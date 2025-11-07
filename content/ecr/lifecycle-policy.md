---
title: "Lifecycle Policies"
date: 2025-01-15
weight: 40
---

## Managing Images with Lifecycle Policies

ECR lifecycle policies help you manage image retention and reduce storage costs by automatically cleaning up unused images.

### Understanding Lifecycle Policies

Lifecycle policies allow you to define rules that:
- Expire images based on age
- Expire images based on count
- Apply to tagged or untagged images
- Prioritize which images to remove first

### Create a Lifecycle Policy

Create a file `lifecycle-policy.json`:

```json
{
  "rules": [
    {
      "rulePriority": 1,
      "description": "Keep last 10 images",
      "selection": {
        "tagStatus": "tagged",
        "tagPrefixList": ["v"],
        "countType": "imageCountMoreThan",
        "countNumber": 10
      },
      "action": {
        "type": "expire"
      }
    },
    {
      "rulePriority": 2,
      "description": "Remove untagged images older than 7 days",
      "selection": {
        "tagStatus": "untagged",
        "countType": "sinceImagePushed",
        "countUnit": "days",
        "countNumber": 7
      },
      "action": {
        "type": "expire"
      }
    }
  ]
}
```

### Apply the Lifecycle Policy

```bash
aws ecr put-lifecycle-policy \
    --repository-name eks-workshop-demo \
    --lifecycle-policy-text file://lifecycle-policy.json \
    --region ${AWS_REGION}
```

### Preview Lifecycle Policy Actions

Before a policy takes effect, you can preview what would be deleted:

```bash
aws ecr get-lifecycle-policy-preview \
    --repository-name eks-workshop-demo \
    --region ${AWS_REGION}
```

If you haven't started a preview yet, start one:

```bash
aws ecr start-lifecycle-policy-preview \
    --repository-name eks-workshop-demo \
    --lifecycle-policy-text file://lifecycle-policy.json \
    --region ${AWS_REGION}
```

Wait a few moments, then check the preview results:

```bash
aws ecr get-lifecycle-policy-preview \
    --repository-name eks-workshop-demo \
    --region ${AWS_REGION}
```

### Example: Keep Only Production Tags

Here's a policy that keeps only production-tagged images:

```json
{
  "rules": [
    {
      "rulePriority": 1,
      "description": "Keep production images",
      "selection": {
        "tagStatus": "tagged",
        "tagPrefixList": ["prod", "production"],
        "countType": "imageCountMoreThan",
        "countNumber": 5
      },
      "action": {
        "type": "expire"
      }
    },
    {
      "rulePriority": 2,
      "description": "Remove development images older than 14 days",
      "selection": {
        "tagStatus": "tagged",
        "tagPrefixList": ["dev", "test"],
        "countType": "sinceImagePushed",
        "countUnit": "days",
        "countNumber": 14
      },
      "action": {
        "type": "expire"
      }
    }
  ]
}
```

### View Current Lifecycle Policy

```bash
aws ecr get-lifecycle-policy \
    --repository-name eks-workshop-demo \
    --region ${AWS_REGION}
```

{{% notice info %}}
Lifecycle policies are evaluated every 24 hours. Images marked for expiration are deleted asynchronously.
{{% /notice %}}

{{% notice warning %}}
Always test your lifecycle policies with preview mode before applying them to production repositories!
{{% /notice %}}
