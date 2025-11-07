const express = require('express');
const app = express();
const port = 3000;

app.get('/', (req, res) => {
  res.json({
    message: 'Hello from ECR Workshop!',
    timestamp: new Date().toISOString(),
    hostname: require('os').hostname(),
    version: '1.0.0'
  });
});

app.get('/health', (req, res) => {
  res.status(200).json({ status: 'healthy' });
});

app.get('/info', (req, res) => {
  res.json({
    app: 'ecr-demo-app',
    version: '1.0.0',
    node_version: process.version,
    uptime: process.uptime()
  });
});

app.listen(port, () => {
  console.log(`App listening on port ${port}`);
});
