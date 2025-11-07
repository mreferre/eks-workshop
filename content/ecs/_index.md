---
title: "Amazon ECS"
chapter: true
weight: 21
draft: false
---

# Amazon Elastic Container Service (ECS)

[Amazon Elastic Container Service (ECS)](https://aws.amazon.com/ecs/) is a fully managed container orchestration service that makes it easy to deploy, manage, and scale containerized applications. While this workshop focuses on Amazon EKS (Kubernetes), understanding ECS provides valuable insights into AWS container orchestration options.

## ECS vs EKS

Both ECS and EKS are container orchestration services, but they have different approaches:

| Feature | Amazon ECS | Amazon EKS |
|---------|-----------|-----------|
| **Orchestration** | AWS proprietary | Kubernetes (open source) |
| **Learning Curve** | Simpler, AWS-native | Steeper, industry standard |
| **Portability** | AWS-specific | Portable across clouds |
| **Control Plane** | Free | Paid ($0.10/hour per cluster) |
| **Integration** | Deep AWS integration | Kubernetes ecosystem |

## In This Module

In this module, we will:

- Create an ECS cluster
- Define ECS tasks and containers
- Deploy services on ECS
- Use AWS Fargate for serverless containers
- Integrate ECS with ECR
- Compare ECS and EKS deployment patterns

## ECS Components

**Cluster**: A logical grouping of tasks or services. Can use EC2 instances or AWS Fargate.

**Task Definition**: Blueprint for your application (similar to a Kubernetes Pod spec). Defines container images, CPU/memory, networking, and IAM roles.

**Task**: Instantiation of a task definition. A running container or set of containers.

**Service**: Ensures a specified number of tasks are running and load balances across them (similar to a Kubernetes Deployment + Service).

**Fargate**: Serverless compute engine for containers. No need to manage EC2 instances.

![ECS Architecture](/images/ecs/overview.png)
