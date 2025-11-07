---
title: "Amazon ECR"
chapter: true
weight: 20
draft: false
---

# Amazon Elastic Container Registry (ECR)

[Amazon Elastic Container Registry (ECR)](https://aws.amazon.com/ecr/) is a fully managed Docker container registry that makes it easy to store, manage, share, and deploy container images. ECR is integrated with Amazon EKS and Amazon ECS, simplifying your development to production workflow.

In this module, we will:

- Create an ECR repository
- Build and tag Docker images
- Push images to ECR
- Pull images from ECR for use in EKS
- Implement lifecycle policies for image management
- Secure our container images with vulnerability scanning

ECR eliminates the need to operate your own container repositories or worry about scaling the underlying infrastructure, and it integrates seamlessly with AWS IAM for authentication and authorization.

![ECR Overview](/images/ecr/overview.png)
