#!/usr/bin/env node
import 'source-map-support/register';
import * as cdk from 'aws-cdk-lib';
import { NetworkStack } from '../lib/network-stack';
import { DatabaseStack } from '../lib/database-stack';
import { StorageStack } from '../lib/storage-stack';
import { CacheStack } from '../lib/cache-stack';
import { ApiStack } from '../lib/api-stack';
import { WorkerStack } from '../lib/worker-stack';
import { CdnStack } from '../lib/cdn-stack';
import { MonitoringStack } from '../lib/monitoring-stack';
import * as fs from 'fs';
import * as path from 'path';

const app = new cdk.App();

// Get environment from context or default to 'dev'
const environment = app.node.tryGetContext('environment') || 'dev';

// Load configuration
const configPath = path.join(__dirname, '..', 'config', `${environment}.json`);
if (!fs.existsSync(configPath)) {
  throw new Error(`Configuration file not found: ${configPath}`);
}

const config = JSON.parse(fs.readFileSync(configPath, 'utf-8'));

// Stack environment configuration
const stackEnv = {
  account: process.env.CDK_DEFAULT_ACCOUNT || config.account,
  region: process.env.CDK_DEFAULT_REGION || config.region,
};

// Create stacks with proper dependencies
const networkStack = new NetworkStack(app, `${config.environment}-CompanyCam-Network`, {
  env: stackEnv,
  config,
  description: `Network infrastructure for CompanyCam ${config.environment} environment`,
});

const databaseStack = new DatabaseStack(app, `${config.environment}-CompanyCam-Database`, {
  env: stackEnv,
  config,
  vpc: networkStack.vpc,
  databaseSecurityGroup: networkStack.databaseSecurityGroup,
  description: `Database infrastructure for CompanyCam ${config.environment} environment`,
});
databaseStack.addDependency(networkStack);

const storageStack = new StorageStack(app, `${config.environment}-CompanyCam-Storage`, {
  env: stackEnv,
  config,
  description: `Storage infrastructure for CompanyCam ${config.environment} environment`,
});

const cacheStack = new CacheStack(app, `${config.environment}-CompanyCam-Cache`, {
  env: stackEnv,
  config,
  vpc: networkStack.vpc,
  cacheSecurityGroup: networkStack.cacheSecurityGroup,
  description: `Cache infrastructure for CompanyCam ${config.environment} environment`,
});
cacheStack.addDependency(networkStack);

const apiStack = new ApiStack(app, `${config.environment}-CompanyCam-Api`, {
  env: stackEnv,
  config,
  vpc: networkStack.vpc,
  lambdaSecurityGroup: networkStack.lambdaSecurityGroup,
  photosBucket: storageStack.photosBucket,
  videosBucket: storageStack.videosBucket,
  reportsBucket: storageStack.reportsBucket,
  databaseSecret: databaseStack.databaseSecret,
  description: `API infrastructure for CompanyCam ${config.environment} environment`,
});
apiStack.addDependency(networkStack);
apiStack.addDependency(storageStack);
apiStack.addDependency(databaseStack);

const workerStack = new WorkerStack(app, `${config.environment}-CompanyCam-Worker`, {
  env: stackEnv,
  config,
  vpc: networkStack.vpc,
  lambdaSecurityGroup: networkStack.lambdaSecurityGroup,
  photosBucket: storageStack.photosBucket,
  videosBucket: storageStack.videosBucket,
  reportsBucket: storageStack.reportsBucket,
  databaseSecret: databaseStack.databaseSecret,
  lambdaRole: apiStack.lambdaRole,
  description: `Worker infrastructure for CompanyCam ${config.environment} environment`,
});
workerStack.addDependency(networkStack);
workerStack.addDependency(storageStack);
workerStack.addDependency(databaseStack);
workerStack.addDependency(apiStack);

const cdnStack = new CdnStack(app, `${config.environment}-CompanyCam-Cdn`, {
  env: stackEnv,
  config,
  photosBucket: storageStack.photosBucket,
  videosBucket: storageStack.videosBucket,
  reportsBucket: storageStack.reportsBucket,
  restApi: apiStack.restApi,
  description: `CDN infrastructure for CompanyCam ${config.environment} environment`,
});
cdnStack.addDependency(storageStack);
cdnStack.addDependency(apiStack);

const monitoringStack = new MonitoringStack(app, `${config.environment}-CompanyCam-Monitoring`, {
  env: stackEnv,
  config,
  database: databaseStack.database,
  restApi: apiStack.restApi,
  photoProcessingQueue: workerStack.photoProcessingQueue,
  videoProcessingQueue: workerStack.videoProcessingQueue,
  reportGenerationQueue: workerStack.reportGenerationQueue,
  notificationQueue: workerStack.notificationQueue,
  description: `Monitoring infrastructure for CompanyCam ${config.environment} environment`,
});
monitoringStack.addDependency(databaseStack);
monitoringStack.addDependency(apiStack);
monitoringStack.addDependency(workerStack);

// Apply global tags to all stacks
const allStacks = [
  networkStack,
  databaseStack,
  storageStack,
  cacheStack,
  apiStack,
  workerStack,
  cdnStack,
  monitoringStack,
];

allStacks.forEach((stack) => {
  Object.entries(config.tags).forEach(([key, value]) => {
    cdk.Tags.of(stack).add(key, value as string);
  });
});

app.synth();
