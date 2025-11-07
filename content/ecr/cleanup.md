---
title: "Cleanup"
date: 2025-01-15
weight: 50
---

## Cleanup ECR Resources

Let's clean up the resources we created in this module.

### Delete Kubernetes Resources

First, remove the deployment and service from EKS:

```bash
kubectl delete deployment ecr-demo
kubectl delete service ecr-demo
```

Verify deletion:

```bash
kubectl get pods -l app=ecr-demo
kubectl get service ecr-demo
```

### Delete ECR Images

Before deleting the repository, we need to delete all images:

```bash
aws ecr batch-delete-image \
    --repository-name eks-workshop-demo \
    --image-ids "$(aws ecr list-images --repository-name eks-workshop-demo --query 'imageIds[*]' --output json)" \
    --region ${AWS_REGION}
```

Or delete images by tag:

```bash
aws ecr batch-delete-image \
    --repository-name eks-workshop-demo \
    --image-ids imageTag=v1 imageTag=latest \
    --region ${AWS_REGION}
```

### Delete ECR Repository

Once all images are deleted, remove the repository:

```bash
aws ecr delete-repository \
    --repository-name eks-workshop-demo \
    --force \
    --region ${AWS_REGION}
```

The `--force` flag will delete the repository even if it contains images.

### Clean Up Local Files

Remove the demo application directory:

```bash
cd ~
rm -rf ~/ecr-demo-app
```

### Verify Cleanup

Confirm the repository is deleted:

```bash
aws ecr describe-repositories \
    --repository-names eks-workshop-demo \
    --region ${AWS_REGION}
```

You should see an error message indicating the repository doesn't exist.

{{% notice tip %}}
If you plan to continue with the ECS module, you may want to keep the ECR repository and images for reuse!
{{% /notice %}}
