#!/bin/bash

# Exit on error
set -e

# Configuration
REPOSITORY_NAME="eks-workshop-demo"
IMAGE_TAG="${1:-latest}"

# Get AWS account ID and region
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
AWS_REGION="${AWS_REGION:-us-west-2}"

# Construct ECR repository URI
ECR_REPOSITORY_URI="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${REPOSITORY_NAME}"

echo "Building Docker image..."
docker build -t ${REPOSITORY_NAME}:${IMAGE_TAG} .

echo "Tagging image for ECR..."
docker tag ${REPOSITORY_NAME}:${IMAGE_TAG} ${ECR_REPOSITORY_URI}:${IMAGE_TAG}
docker tag ${REPOSITORY_NAME}:${IMAGE_TAG} ${ECR_REPOSITORY_URI}:latest

echo "Authenticating Docker with ECR..."
aws ecr get-login-password --region ${AWS_REGION} | \
    docker login --username AWS --password-stdin ${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com

echo "Pushing image to ECR..."
docker push ${ECR_REPOSITORY_URI}:${IMAGE_TAG}
docker push ${ECR_REPOSITORY_URI}:latest

echo "Successfully pushed ${ECR_REPOSITORY_URI}:${IMAGE_TAG}"
echo "Image URI: ${ECR_REPOSITORY_URI}:${IMAGE_TAG}"
