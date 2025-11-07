---
title: "Load Balancing with ALB"
date: 2025-01-15
weight: 35
---

## Adding an Application Load Balancer

Let's enhance our ECS service with an Application Load Balancer for better traffic distribution and health checking.

### Create Target Group

```bash
export TARGET_GROUP_ARN=$(aws elbv2 create-target-group \
    --name ecs-demo-tg \
    --protocol HTTP \
    --port 3000 \
    --vpc-id ${VPC_ID} \
    --target-type ip \
    --health-check-path /health \
    --health-check-interval-seconds 30 \
    --health-check-timeout-seconds 5 \
    --healthy-threshold-count 2 \
    --unhealthy-threshold-count 3 \
    --region ${AWS_REGION} \
    --query 'TargetGroups[0].TargetGroupArn' \
    --output text)

echo "Target Group ARN: ${TARGET_GROUP_ARN}"
```

### Create Application Load Balancer

```bash
# Create ALB
export ALB_ARN=$(aws elbv2 create-load-balancer \
    --name ecs-demo-alb \
    --subnets ${SUBNET_IDS} \
    --security-groups ${SECURITY_GROUP_ID} \
    --scheme internet-facing \
    --type application \
    --ip-address-type ipv4 \
    --region ${AWS_REGION} \
    --query 'LoadBalancers[0].LoadBalancerArn' \
    --output text)

# Get ALB DNS name
export ALB_DNS=$(aws elbv2 describe-load-balancers \
    --load-balancer-arns ${ALB_ARN} \
    --query 'LoadBalancers[0].DNSName' \
    --output text \
    --region ${AWS_REGION})

echo "ALB DNS: ${ALB_DNS}"
```

### Update Security Group for ALB

```bash
# Allow HTTP traffic to ALB
aws ec2 authorize-security-group-ingress \
    --group-id ${SECURITY_GROUP_ID} \
    --protocol tcp \
    --port 80 \
    --cidr 0.0.0.0/0 \
    --region ${AWS_REGION}
```

### Create Listener

```bash
aws elbv2 create-listener \
    --load-balancer-arn ${ALB_ARN} \
    --protocol HTTP \
    --port 80 \
    --default-actions Type=forward,TargetGroupArn=${TARGET_GROUP_ARN} \
    --region ${AWS_REGION}
```

### Update ECS Service with Load Balancer

First, delete the existing service:

```bash
aws ecs update-service \
    --cluster ${ECS_CLUSTER_NAME} \
    --service ecr-demo-service \
    --desired-count 0 \
    --region ${AWS_REGION}

aws ecs delete-service \
    --cluster ${ECS_CLUSTER_NAME} \
    --service ecr-demo-service \
    --region ${AWS_REGION}
```

Wait for service deletion:

```bash
aws ecs wait services-inactive \
    --cluster ${ECS_CLUSTER_NAME} \
    --services ecr-demo-service \
    --region ${AWS_REGION}
```

Create new service with load balancer:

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
    --load-balancers "targetGroupArn=${TARGET_GROUP_ARN},containerName=ecr-demo,containerPort=3000" \
    --health-check-grace-period-seconds 60 \
    --region ${AWS_REGION}
```

### Test Load Balancer

Wait for tasks to become healthy (2-3 minutes):

```bash
aws elbv2 describe-target-health \
    --target-group-arn ${TARGET_GROUP_ARN} \
    --region ${AWS_REGION}
```

Test the application through the ALB:

```bash
curl http://${ALB_DNS}
```

Make multiple requests to see different hostnames:

```bash
for i in {1..10}; do
  curl -s http://${ALB_DNS} | jq -r '.hostname'
done
```

You should see requests distributed across different tasks!

### Benefits of ALB Integration

**Health Checking**: ALB automatically routes traffic away from unhealthy tasks

**SSL/TLS Termination**: Add HTTPS at the load balancer level

**Path-Based Routing**: Route different URLs to different services

**WebSocket Support**: Persistent connections for real-time apps

**Integration**: ECS automatically registers/deregisters tasks with the target group

### Monitoring

View ALB metrics:

```bash
aws cloudwatch get-metric-statistics \
    --namespace AWS/ApplicationELB \
    --metric-name RequestCount \
    --dimensions Name=LoadBalancer,Value=$(echo ${ALB_ARN} | cut -d: -f6) \
    --start-time $(date -u -d '10 minutes ago' +%Y-%m-%dT%H:%M:%S) \
    --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
    --period 300 \
    --statistics Sum \
    --region ${AWS_REGION}
```

{{% notice info %}}
ALB health checks are independent of ECS task health checks. Configure both for optimal reliability.
{{% /notice %}}

### ECS + ALB vs Kubernetes + LoadBalancer Service

| ECS + ALB | Kubernetes |
|-----------|-----------|
| ECS Service + Target Group | Service type: LoadBalancer |
| ALB Listener Rules | Ingress rules |
| Target Health | Pod readiness probes |
| Auto registration | Cloud provider controller |
