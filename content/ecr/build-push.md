---
title: "Build and Push Images"
date: 2025-01-15
weight: 20
---

## Building and Pushing Container Images to ECR

Now that we have an ECR repository, let's build a sample application and push it to ECR.

### Create a Sample Application

First, let's create a simple Node.js application:

```bash
mkdir ~/ecr-demo-app
cd ~/ecr-demo-app
```

Create a simple `app.js` file:

```javascript
const express = require('express');
const app = express();
const port = 3000;

app.get('/', (req, res) => {
  res.json({
    message: 'Hello from ECR Workshop!',
    timestamp: new Date().toISOString(),
    hostname: require('os').hostname()
  });
});

app.get('/health', (req, res) => {
  res.status(200).json({ status: 'healthy' });
});

app.listen(port, () => {
  console.log(`App listening on port ${port}`);
});
```

Create a `package.json`:

```json
{
  "name": "ecr-demo-app",
  "version": "1.0.0",
  "description": "Demo app for ECR workshop",
  "main": "app.js",
  "scripts": {
    "start": "node app.js"
  },
  "dependencies": {
    "express": "^4.18.2"
  }
}
```

Create a `Dockerfile`:

```dockerfile
FROM node:18-alpine

WORKDIR /app

COPY package*.json ./
RUN npm install --production

COPY app.js ./

EXPOSE 3000

CMD ["npm", "start"]
```

### Authenticate Docker to ECR

Before pushing images, authenticate Docker with your ECR registry:

```bash
aws ecr get-login-password --region ${AWS_REGION} | \
    docker login --username AWS --password-stdin ${ECR_REPOSITORY_URI%/*}
```

{{% notice tip %}}
This authentication token is valid for 12 hours. You'll need to re-authenticate if it expires.
{{% /notice %}}

### Build the Docker Image

```bash
docker build -t eks-workshop-demo:v1 .
```

### Tag the Image for ECR

```bash
docker tag eks-workshop-demo:v1 ${ECR_REPOSITORY_URI}:v1
docker tag eks-workshop-demo:v1 ${ECR_REPOSITORY_URI}:latest
```

### Push the Image to ECR

```bash
docker push ${ECR_REPOSITORY_URI}:v1
docker push ${ECR_REPOSITORY_URI}:latest
```

### Verify the Push

```bash
aws ecr list-images \
    --repository-name eks-workshop-demo \
    --region ${AWS_REGION}
```

You can also view detailed information about an image:

```bash
aws ecr describe-images \
    --repository-name eks-workshop-demo \
    --region ${AWS_REGION}
```

{{% notice info %}}
ECR automatically scans your image for vulnerabilities if you enabled `scanOnPush`. Check the scan results in the AWS Console or using `aws ecr describe-image-scan-findings`.
{{% /notice %}}
