---
title: "Pull and Deploy to EKS"
date: 2025-01-15
weight: 30
---

## Pulling ECR Images in Kubernetes

Now let's deploy our ECR image to our EKS cluster.

### Configure IAM for EKS Nodes

Your EKS nodes need permission to pull images from ECR. The default Amazon EKS node IAM role includes the necessary permissions. Verify this with:

```bash
aws iam list-attached-role-policies \
    --role-name $(aws iam list-roles --query 'Roles[?contains(RoleName, `eksctl-`) && contains(RoleName, `NodeInstanceRole`)].RoleName' --output text | head -1)
```

You should see `AmazonEC2ContainerRegistryReadOnly` policy attached.

### Create a Kubernetes Deployment

Create a deployment manifest `ecr-demo-deployment.yaml`:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ecr-demo
  labels:
    app: ecr-demo
spec:
  replicas: 3
  selector:
    matchLabels:
      app: ecr-demo
  template:
    metadata:
      labels:
        app: ecr-demo
    spec:
      containers:
      - name: ecr-demo
        image: ${ECR_REPOSITORY_URI}:latest
        ports:
        - containerPort: 3000
        resources:
          requests:
            memory: "64Mi"
            cpu: "100m"
          limits:
            memory: "128Mi"
            cpu: "200m"
        livenessProbe:
          httpGet:
            path: /health
            port: 3000
          initialDelaySeconds: 10
          periodSeconds: 5
        readinessProbe:
          httpGet:
            path: /health
            port: 3000
          initialDelaySeconds: 5
          periodSeconds: 3
---
apiVersion: v1
kind: Service
metadata:
  name: ecr-demo
spec:
  type: LoadBalancer
  selector:
    app: ecr-demo
  ports:
  - protocol: TCP
    port: 80
    targetPort: 3000
```

### Deploy to EKS

First, substitute the ECR repository URI:

```bash
cd ~/ecr-demo-app
envsubst < ecr-demo-deployment.yaml | kubectl apply -f -
```

Or manually replace the image URI and apply:

```bash
sed "s|\${ECR_REPOSITORY_URI}|${ECR_REPOSITORY_URI}|g" ecr-demo-deployment.yaml | kubectl apply -f -
```

### Verify the Deployment

Check pod status:

```bash
kubectl get pods -l app=ecr-demo
```

View pod details to confirm ECR image pull:

```bash
kubectl describe pod -l app=ecr-demo | grep -A 5 "Events:"
```

You should see events indicating successful image pull from ECR:

```
Events:
  Type    Reason     Age   From               Message
  ----    ------     ----  ----               -------
  Normal  Pulling    30s   kubelet            Pulling image "123456789012.dkr.ecr.us-west-2.amazonaws.com/eks-workshop-demo:latest"
  Normal  Pulled     25s   kubelet            Successfully pulled image
  Normal  Created    25s   kubelet            Created container ecr-demo
  Normal  Started    25s   kubelet            Started container ecr-demo
```

### Test the Application

Get the LoadBalancer URL:

```bash
kubectl get service ecr-demo
```

Wait for the external IP to be assigned, then test:

```bash
export LB_URL=$(kubectl get service ecr-demo -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
curl http://${LB_URL}
```

You should see:

```json
{
  "message": "Hello from ECR Workshop!",
  "timestamp": "2025-01-15T10:30:45.123Z",
  "hostname": "ecr-demo-7d9f8c5b4-xyz12"
}
```

{{% notice tip %}}
EKS automatically handles ECR authentication for pods. No image pull secrets are needed when using ECR with EKS in the same AWS account!
{{% /notice %}}
