import * as cdk from 'aws-cdk-lib';
import * as apigateway from 'aws-cdk-lib/aws-apigateway';
import * as apigatewayv2 from 'aws-cdk-lib/aws-apigatewayv2';
import * as lambda from 'aws-cdk-lib/aws-lambda';
import * as ec2 from 'aws-cdk-lib/aws-ec2';
import * as iam from 'aws-cdk-lib/aws-iam';
import * as logs from 'aws-cdk-lib/aws-logs';
import * as s3 from 'aws-cdk-lib/aws-s3';
import * as secretsmanager from 'aws-cdk-lib/aws-secretsmanager';
import { Construct } from 'constructs';

export interface ApiStackProps extends cdk.StackProps {
  config: any;
  vpc: ec2.Vpc;
  lambdaSecurityGroup: ec2.SecurityGroup;
  photosBucket: s3.Bucket;
  videosBucket: s3.Bucket;
  reportsBucket: s3.Bucket;
  databaseSecret: secretsmanager.Secret;
}

export class ApiStack extends cdk.Stack {
  public readonly restApi: apigateway.RestApi;
  public readonly webSocketApi: apigatewayv2.CfnApi;
  public readonly lambdaRole: iam.Role;

  constructor(scope: Construct, id: string, props: ApiStackProps) {
    super(scope, id, props);

    const { config, vpc, lambdaSecurityGroup, photosBucket, videosBucket, reportsBucket, databaseSecret } = props;

    // IAM role for Lambda functions
    this.lambdaRole = new iam.Role(this, 'LambdaExecutionRole', {
      roleName: `${config.environment}-companycam-lambda-role`,
      assumedBy: new iam.ServicePrincipal('lambda.amazonaws.com'),
      managedPolicies: [
        iam.ManagedPolicy.fromAwsManagedPolicyName('service-role/AWSLambdaVPCAccessExecutionRole'),
        iam.ManagedPolicy.fromAwsManagedPolicyName('service-role/AWSLambdaBasicExecutionRole'),
      ],
    });

    // Grant S3 permissions
    photosBucket.grantReadWrite(this.lambdaRole);
    videosBucket.grantReadWrite(this.lambdaRole);
    reportsBucket.grantReadWrite(this.lambdaRole);

    // Grant Secrets Manager permissions
    databaseSecret.grantRead(this.lambdaRole);

    // Grant SSM Parameter Store permissions
    this.lambdaRole.addToPolicy(new iam.PolicyStatement({
      effect: iam.Effect.ALLOW,
      actions: [
        'ssm:GetParameter',
        'ssm:GetParameters',
        'ssm:GetParametersByPath',
      ],
      resources: [
        `arn:aws:ssm:${this.region}:${this.account}:parameter/${config.environment}/companycam/*`,
      ],
    }));

    // Lambda layer for common dependencies
    const dependenciesLayer = new lambda.LayerVersion(this, 'DependenciesLayer', {
      layerVersionName: `${config.environment}-companycam-dependencies`,
      description: 'Common dependencies for Lambda functions',
      compatibleRuntimes: [lambda.Runtime.NODEJS_18_X],
      removalPolicy: cdk.RemovalPolicy.DESTROY,
    });

    // Environment variables for all Lambda functions
    const lambdaEnvironment = {
      ENVIRONMENT: config.environment,
      REGION: this.region,
      PHOTOS_BUCKET: photosBucket.bucketName,
      VIDEOS_BUCKET: videosBucket.bucketName,
      REPORTS_BUCKET: reportsBucket.bucketName,
      DATABASE_SECRET_ARN: databaseSecret.secretArn,
    };

    // REST API Gateway
    const logGroup = new logs.LogGroup(this, 'ApiGatewayAccessLogs', {
      logGroupName: `/aws/apigateway/${config.environment}-companycam-rest-api`,
      retention: logs.RetentionDays.ONE_MONTH,
      removalPolicy: cdk.RemovalPolicy.DESTROY,
    });

    this.restApi = new apigateway.RestApi(this, 'RestApi', {
      restApiName: `${config.environment}-companycam-rest-api`,
      description: 'CompanyCam REST API',
      deployOptions: {
        stageName: config.environment,
        loggingLevel: apigateway.MethodLoggingLevel.INFO,
        dataTraceEnabled: true,
        metricsEnabled: true,
        accessLogDestination: new apigateway.LogGroupLogDestination(logGroup),
        accessLogFormat: apigateway.AccessLogFormat.jsonWithStandardFields(),
        throttlingRateLimit: config.apiGateway.throttleRateLimit,
        throttlingBurstLimit: config.apiGateway.throttleBurstLimit,
      },
      defaultCorsPreflightOptions: {
        allowOrigins: apigateway.Cors.ALL_ORIGINS,
        allowMethods: apigateway.Cors.ALL_METHODS,
        allowHeaders: [
          'Content-Type',
          'X-Amz-Date',
          'Authorization',
          'X-Api-Key',
          'X-Amz-Security-Token',
        ],
      },
      cloudWatchRole: true,
    });

    // Lambda functions for API endpoints
    const apiLambdaProps = {
      runtime: lambda.Runtime.NODEJS_18_X,
      memorySize: config.lambda.memorySize,
      timeout: cdk.Duration.seconds(config.lambda.timeout),
      environment: lambdaEnvironment,
      vpc,
      vpcSubnets: { subnetType: ec2.SubnetType.PRIVATE_WITH_EGRESS },
      securityGroups: [lambdaSecurityGroup],
      role: this.lambdaRole,
      layers: [dependenciesLayer],
      reservedConcurrentExecutions: config.lambda.reservedConcurrentExecutions,
    };

    // Projects API
    const projectsLambda = new lambda.Function(this, 'ProjectsFunction', {
      ...apiLambdaProps,
      functionName: `${config.environment}-companycam-projects`,
      handler: 'index.handler',
      code: lambda.Code.fromInline(`
        exports.handler = async (event) => {
          return {
            statusCode: 200,
            body: JSON.stringify({ message: 'Projects API endpoint' }),
          };
        };
      `),
    });

    const projects = this.restApi.root.addResource('projects');
    projects.addMethod('GET', new apigateway.LambdaIntegration(projectsLambda));
    projects.addMethod('POST', new apigateway.LambdaIntegration(projectsLambda));

    const projectById = projects.addResource('{id}');
    projectById.addMethod('GET', new apigateway.LambdaIntegration(projectsLambda));
    projectById.addMethod('PUT', new apigateway.LambdaIntegration(projectsLambda));
    projectById.addMethod('DELETE', new apigateway.LambdaIntegration(projectsLambda));

    // Photos API
    const photosLambda = new lambda.Function(this, 'PhotosFunction', {
      ...apiLambdaProps,
      functionName: `${config.environment}-companycam-photos`,
      handler: 'index.handler',
      code: lambda.Code.fromInline(`
        exports.handler = async (event) => {
          return {
            statusCode: 200,
            body: JSON.stringify({ message: 'Photos API endpoint' }),
          };
        };
      `),
    });

    const photos = this.restApi.root.addResource('photos');
    photos.addMethod('GET', new apigateway.LambdaIntegration(photosLambda));
    photos.addMethod('POST', new apigateway.LambdaIntegration(photosLambda));

    const photoById = photos.addResource('{id}');
    photoById.addMethod('GET', new apigateway.LambdaIntegration(photosLambda));
    photoById.addMethod('DELETE', new apigateway.LambdaIntegration(photosLambda));

    // Users API
    const usersLambda = new lambda.Function(this, 'UsersFunction', {
      ...apiLambdaProps,
      functionName: `${config.environment}-companycam-users`,
      handler: 'index.handler',
      code: lambda.Code.fromInline(`
        exports.handler = async (event) => {
          return {
            statusCode: 200,
            body: JSON.stringify({ message: 'Users API endpoint' }),
          };
        };
      `),
    });

    const users = this.restApi.root.addResource('users');
    users.addMethod('GET', new apigateway.LambdaIntegration(usersLambda));
    users.addMethod('POST', new apigateway.LambdaIntegration(usersLambda));

    // WebSocket API for real-time updates
    this.webSocketApi = new apigatewayv2.CfnApi(this, 'WebSocketApi', {
      name: `${config.environment}-companycam-websocket-api`,
      protocolType: 'WEBSOCKET',
      routeSelectionExpression: '$request.body.action',
    });

    // Apply tags
    Object.entries(config.tags).forEach(([key, value]) => {
      cdk.Tags.of(this).add(key, value as string);
    });

    // Outputs
    new cdk.CfnOutput(this, 'RestApiUrl', {
      value: this.restApi.url,
      description: 'REST API URL',
      exportName: `${config.environment}-rest-api-url`,
    });

    new cdk.CfnOutput(this, 'RestApiId', {
      value: this.restApi.restApiId,
      description: 'REST API ID',
      exportName: `${config.environment}-rest-api-id`,
    });

    new cdk.CfnOutput(this, 'WebSocketApiId', {
      value: this.webSocketApi.ref,
      description: 'WebSocket API ID',
      exportName: `${config.environment}-websocket-api-id`,
    });
  }
}
