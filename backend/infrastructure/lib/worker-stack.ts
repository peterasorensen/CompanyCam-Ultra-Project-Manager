import * as cdk from 'aws-cdk-lib';
import * as lambda from 'aws-cdk-lib/aws-lambda';
import * as sqs from 'aws-cdk-lib/aws-sqs';
import * as ec2 from 'aws-cdk-lib/aws-ec2';
import * as iam from 'aws-cdk-lib/aws-iam';
import * as s3 from 'aws-cdk-lib/aws-s3';
import * as secretsmanager from 'aws-cdk-lib/aws-secretsmanager';
import * as lambdaEventSources from 'aws-cdk-lib/aws-lambda-event-sources';
import { Construct } from 'constructs';

export interface WorkerStackProps extends cdk.StackProps {
  config: any;
  vpc: ec2.Vpc;
  lambdaSecurityGroup: ec2.SecurityGroup;
  photosBucket: s3.Bucket;
  videosBucket: s3.Bucket;
  reportsBucket: s3.Bucket;
  databaseSecret: secretsmanager.Secret;
  lambdaRole: iam.Role;
}

export class WorkerStack extends cdk.Stack {
  public readonly photoProcessingQueue: sqs.Queue;
  public readonly videoProcessingQueue: sqs.Queue;
  public readonly reportGenerationQueue: sqs.Queue;
  public readonly notificationQueue: sqs.Queue;

  constructor(scope: Construct, id: string, props: WorkerStackProps) {
    super(scope, id, props);

    const { config, vpc, lambdaSecurityGroup, photosBucket, videosBucket, reportsBucket, databaseSecret, lambdaRole } = props;

    // Dead Letter Queues
    const photosDLQ = new sqs.Queue(this, 'PhotoProcessingDLQ', {
      queueName: `${config.environment}-companycam-photo-processing-dlq`,
      retentionPeriod: cdk.Duration.days(14),
      encryption: sqs.QueueEncryption.KMS_MANAGED,
    });

    const videosDLQ = new sqs.Queue(this, 'VideoProcessingDLQ', {
      queueName: `${config.environment}-companycam-video-processing-dlq`,
      retentionPeriod: cdk.Duration.days(14),
      encryption: sqs.QueueEncryption.KMS_MANAGED,
    });

    const reportsDLQ = new sqs.Queue(this, 'ReportGenerationDLQ', {
      queueName: `${config.environment}-companycam-report-generation-dlq`,
      retentionPeriod: cdk.Duration.days(14),
      encryption: sqs.QueueEncryption.KMS_MANAGED,
    });

    const notificationsDLQ = new sqs.Queue(this, 'NotificationDLQ', {
      queueName: `${config.environment}-companycam-notification-dlq`,
      retentionPeriod: cdk.Duration.days(14),
      encryption: sqs.QueueEncryption.KMS_MANAGED,
    });

    // Main SQS Queues
    this.photoProcessingQueue = new sqs.Queue(this, 'PhotoProcessingQueue', {
      queueName: `${config.environment}-companycam-photo-processing`,
      visibilityTimeout: cdk.Duration.seconds(300),
      retentionPeriod: cdk.Duration.days(4),
      encryption: sqs.QueueEncryption.KMS_MANAGED,
      deadLetterQueue: {
        queue: photosDLQ,
        maxReceiveCount: 3,
      },
    });

    this.videoProcessingQueue = new sqs.Queue(this, 'VideoProcessingQueue', {
      queueName: `${config.environment}-companycam-video-processing`,
      visibilityTimeout: cdk.Duration.seconds(900),
      retentionPeriod: cdk.Duration.days(4),
      encryption: sqs.QueueEncryption.KMS_MANAGED,
      deadLetterQueue: {
        queue: videosDLQ,
        maxReceiveCount: 3,
      },
    });

    this.reportGenerationQueue = new sqs.Queue(this, 'ReportGenerationQueue', {
      queueName: `${config.environment}-companycam-report-generation`,
      visibilityTimeout: cdk.Duration.seconds(300),
      retentionPeriod: cdk.Duration.days(4),
      encryption: sqs.QueueEncryption.KMS_MANAGED,
      deadLetterQueue: {
        queue: reportsDLQ,
        maxReceiveCount: 3,
      },
    });

    this.notificationQueue = new sqs.Queue(this, 'NotificationQueue', {
      queueName: `${config.environment}-companycam-notification`,
      visibilityTimeout: cdk.Duration.seconds(30),
      retentionPeriod: cdk.Duration.days(4),
      encryption: sqs.QueueEncryption.KMS_MANAGED,
      deadLetterQueue: {
        queue: notificationsDLQ,
        maxReceiveCount: 5,
      },
    });

    // Environment variables for worker Lambda functions
    const lambdaEnvironment = {
      ENVIRONMENT: config.environment,
      REGION: this.region,
      PHOTOS_BUCKET: photosBucket.bucketName,
      VIDEOS_BUCKET: videosBucket.bucketName,
      REPORTS_BUCKET: reportsBucket.bucketName,
      DATABASE_SECRET_ARN: databaseSecret.secretArn,
    };

    // Lambda layer for worker dependencies
    const workerDependenciesLayer = new lambda.LayerVersion(this, 'WorkerDependenciesLayer', {
      layerVersionName: `${config.environment}-companycam-worker-dependencies`,
      description: 'Common dependencies for worker Lambda functions',
      compatibleRuntimes: [lambda.Runtime.NODEJS_18_X],
      removalPolicy: cdk.RemovalPolicy.DESTROY,
    });

    // Photo Processing Worker
    const photoProcessingWorker = new lambda.Function(this, 'PhotoProcessingWorker', {
      functionName: `${config.environment}-companycam-photo-processing-worker`,
      runtime: lambda.Runtime.NODEJS_18_X,
      handler: 'index.handler',
      code: lambda.Code.fromInline(`
        exports.handler = async (event) => {
          console.log('Processing photos:', JSON.stringify(event));
          // Photo processing logic: resize, optimize, generate thumbnails
          for (const record of event.Records) {
            const message = JSON.parse(record.body);
            console.log('Processing photo:', message);
          }
          return { statusCode: 200 };
        };
      `),
      memorySize: 2048,
      timeout: cdk.Duration.seconds(300),
      environment: lambdaEnvironment,
      vpc,
      vpcSubnets: { subnetType: ec2.SubnetType.PRIVATE_WITH_EGRESS },
      securityGroups: [lambdaSecurityGroup],
      role: lambdaRole,
      layers: [workerDependenciesLayer],
      reservedConcurrentExecutions: config.lambda.reservedConcurrentExecutions,
    });

    photoProcessingWorker.addEventSource(new lambdaEventSources.SqsEventSource(this.photoProcessingQueue, {
      batchSize: 5,
      maxBatchingWindow: cdk.Duration.seconds(10),
    }));

    // Video Processing Worker
    const videoProcessingWorker = new lambda.Function(this, 'VideoProcessingWorker', {
      functionName: `${config.environment}-companycam-video-processing-worker`,
      runtime: lambda.Runtime.NODEJS_18_X,
      handler: 'index.handler',
      code: lambda.Code.fromInline(`
        exports.handler = async (event) => {
          console.log('Processing videos:', JSON.stringify(event));
          // Video processing logic: transcode, generate thumbnails
          for (const record of event.Records) {
            const message = JSON.parse(record.body);
            console.log('Processing video:', message);
          }
          return { statusCode: 200 };
        };
      `),
      memorySize: 3008,
      timeout: cdk.Duration.seconds(900),
      environment: lambdaEnvironment,
      vpc,
      vpcSubnets: { subnetType: ec2.SubnetType.PRIVATE_WITH_EGRESS },
      securityGroups: [lambdaSecurityGroup],
      role: lambdaRole,
      layers: [workerDependenciesLayer],
      reservedConcurrentExecutions: Math.floor(config.lambda.reservedConcurrentExecutions / 2),
    });

    videoProcessingWorker.addEventSource(new lambdaEventSources.SqsEventSource(this.videoProcessingQueue, {
      batchSize: 1,
    }));

    // Report Generation Worker
    const reportGenerationWorker = new lambda.Function(this, 'ReportGenerationWorker', {
      functionName: `${config.environment}-companycam-report-generation-worker`,
      runtime: lambda.Runtime.NODEJS_18_X,
      handler: 'index.handler',
      code: lambda.Code.fromInline(`
        exports.handler = async (event) => {
          console.log('Generating reports:', JSON.stringify(event));
          // Report generation logic: PDF generation, data aggregation
          for (const record of event.Records) {
            const message = JSON.parse(record.body);
            console.log('Generating report:', message);
          }
          return { statusCode: 200 };
        };
      `),
      memorySize: 1024,
      timeout: cdk.Duration.seconds(300),
      environment: lambdaEnvironment,
      vpc,
      vpcSubnets: { subnetType: ec2.SubnetType.PRIVATE_WITH_EGRESS },
      securityGroups: [lambdaSecurityGroup],
      role: lambdaRole,
      layers: [workerDependenciesLayer],
      reservedConcurrentExecutions: config.lambda.reservedConcurrentExecutions,
    });

    reportGenerationWorker.addEventSource(new lambdaEventSources.SqsEventSource(this.reportGenerationQueue, {
      batchSize: 3,
      maxBatchingWindow: cdk.Duration.seconds(5),
    }));

    // Notification Worker
    const notificationWorker = new lambda.Function(this, 'NotificationWorker', {
      functionName: `${config.environment}-companycam-notification-worker`,
      runtime: lambda.Runtime.NODEJS_18_X,
      handler: 'index.handler',
      code: lambda.Code.fromInline(`
        exports.handler = async (event) => {
          console.log('Sending notifications:', JSON.stringify(event));
          // Notification logic: email, SMS, push notifications
          for (const record of event.Records) {
            const message = JSON.parse(record.body);
            console.log('Sending notification:', message);
          }
          return { statusCode: 200 };
        };
      `),
      memorySize: 512,
      timeout: cdk.Duration.seconds(30),
      environment: lambdaEnvironment,
      vpc,
      vpcSubnets: { subnetType: ec2.SubnetType.PRIVATE_WITH_EGRESS },
      securityGroups: [lambdaSecurityGroup],
      role: lambdaRole,
      layers: [workerDependenciesLayer],
      reservedConcurrentExecutions: config.lambda.reservedConcurrentExecutions,
    });

    notificationWorker.addEventSource(new lambdaEventSources.SqsEventSource(this.notificationQueue, {
      batchSize: 10,
      maxBatchingWindow: cdk.Duration.seconds(5),
    }));

    // Apply tags
    Object.entries(config.tags).forEach(([key, value]) => {
      cdk.Tags.of(this).add(key, value as string);
    });

    // Outputs
    new cdk.CfnOutput(this, 'PhotoProcessingQueueUrl', {
      value: this.photoProcessingQueue.queueUrl,
      description: 'Photo Processing Queue URL',
      exportName: `${config.environment}-photo-processing-queue-url`,
    });

    new cdk.CfnOutput(this, 'VideoProcessingQueueUrl', {
      value: this.videoProcessingQueue.queueUrl,
      description: 'Video Processing Queue URL',
      exportName: `${config.environment}-video-processing-queue-url`,
    });

    new cdk.CfnOutput(this, 'ReportGenerationQueueUrl', {
      value: this.reportGenerationQueue.queueUrl,
      description: 'Report Generation Queue URL',
      exportName: `${config.environment}-report-generation-queue-url`,
    });

    new cdk.CfnOutput(this, 'NotificationQueueUrl', {
      value: this.notificationQueue.queueUrl,
      description: 'Notification Queue URL',
      exportName: `${config.environment}-notification-queue-url`,
    });
  }
}
