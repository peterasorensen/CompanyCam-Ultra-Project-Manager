#!/usr/bin/env node
import 'source-map-support/register';
import * as cdk from 'aws-cdk-lib';
import { SimpleStack } from '../lib/simple-stack';
import * as fs from 'fs';
import * as path from 'path';
import * as dotenv from 'dotenv';

// Load environment variables from backend/.env file
// Use absolute path by resolving from this file's location
const envPath = path.resolve(__dirname, '../../.env');
console.log('Loading .env from:', envPath);
const result = dotenv.config({ path: envPath });
if (result.error) {
  console.error('Error loading .env file:', result.error);
} else {
  console.log(`Loaded ${Object.keys(result.parsed || {}).length} environment variables from .env`);
}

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

// ONE SIMPLE STACK - RDS + S3 + Lambda + API Gateway
const simpleStack = new SimpleStack(app, `${config.environment}-CompanyCam`, {
  env: stackEnv,
  config,
  description: `Simple CompanyCam infrastructure for ${config.environment} environment`,
});

// Apply global tags
Object.entries(config.tags).forEach(([key, value]) => {
  cdk.Tags.of(simpleStack).add(key, value as string);
});

app.synth();
