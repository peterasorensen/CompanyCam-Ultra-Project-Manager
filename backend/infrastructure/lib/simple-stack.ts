import * as cdk from 'aws-cdk-lib';
import * as rds from 'aws-cdk-lib/aws-rds';
import * as ec2 from 'aws-cdk-lib/aws-ec2';
import * as s3 from 'aws-cdk-lib/aws-s3';
import * as lambda from 'aws-cdk-lib/aws-lambda';
import * as nodejs from 'aws-cdk-lib/aws-lambda-nodejs';
import * as apigateway from 'aws-cdk-lib/aws-apigateway';
import * as cognito from 'aws-cdk-lib/aws-cognito';
import * as iam from 'aws-cdk-lib/aws-iam';
import * as secretsmanager from 'aws-cdk-lib/aws-secretsmanager';
import * as ssm from 'aws-cdk-lib/aws-ssm';
import * as logs from 'aws-cdk-lib/aws-logs';
import { Construct } from 'constructs';
import * as path from 'path';

export interface SimpleStackProps extends cdk.StackProps {
  config: any;
}

export class SimpleStack extends cdk.Stack {
  constructor(scope: Construct, id: string, props: SimpleStackProps) {
    super(scope, id, props);

    const { config } = props;

    // ========================================
    // S3 BUCKETS - Simple storage
    // ========================================
    const photosBucket = new s3.Bucket(this, 'PhotosBucket', {
      bucketName: `${config.environment}-companycam-photos-${this.account}`,
      versioned: false,
      removalPolicy: cdk.RemovalPolicy.DESTROY,
      autoDeleteObjects: true,
      publicReadAccess: true,
      blockPublicAccess: s3.BlockPublicAccess.BLOCK_ACLS,
      cors: [{
        allowedMethods: [s3.HttpMethods.GET, s3.HttpMethods.PUT, s3.HttpMethods.POST],
        allowedOrigins: ['*'],
        allowedHeaders: ['*'],
      }],
    });

    // Grant public read access to all objects
    photosBucket.addToResourcePolicy(new iam.PolicyStatement({
      effect: iam.Effect.ALLOW,
      principals: [new iam.AnyPrincipal()],
      actions: ['s3:GetObject'],
      resources: [photosBucket.arnForObjects('*')],
    }));

    const videosBucket = new s3.Bucket(this, 'VideosBucket', {
      bucketName: `${config.environment}-companycam-videos-${this.account}`,
      versioned: false,
      removalPolicy: cdk.RemovalPolicy.DESTROY,
      autoDeleteObjects: true,
      publicReadAccess: true,
      blockPublicAccess: s3.BlockPublicAccess.BLOCK_ACLS,
      cors: [{
        allowedMethods: [s3.HttpMethods.GET, s3.HttpMethods.PUT, s3.HttpMethods.POST],
        allowedOrigins: ['*'],
        allowedHeaders: ['*'],
      }],
    });

    // Grant public read access to all objects
    videosBucket.addToResourcePolicy(new iam.PolicyStatement({
      effect: iam.Effect.ALLOW,
      principals: [new iam.AnyPrincipal()],
      actions: ['s3:GetObject'],
      resources: [videosBucket.arnForObjects('*')],
    }));

    const reportsBucket = new s3.Bucket(this, 'ReportsBucket', {
      bucketName: `${config.environment}-companycam-reports-${this.account}`,
      versioned: false,
      removalPolicy: cdk.RemovalPolicy.DESTROY,
      autoDeleteObjects: true,
    });

    // ========================================
    // COGNITO - Managed Auth (way better than DIY!)
    // ========================================
    const userPool = new cognito.UserPool(this, 'UserPool', {
      userPoolName: `${config.environment}-companycam-users`,
      selfSignUpEnabled: true,
      signInAliases: {
        email: true,
      },
      autoVerify: {
        email: true,
      },
      passwordPolicy: {
        minLength: 8,
        requireLowercase: true,
        requireUppercase: true,
        requireDigits: true,
        requireSymbols: false,
      },
      accountRecovery: cognito.AccountRecovery.EMAIL_ONLY,
      removalPolicy: cdk.RemovalPolicy.DESTROY,
    });

    // Cognito App Client for mobile app
    const userPoolClient = userPool.addClient('AppClient', {
      userPoolClientName: `${config.environment}-companycam-app`,
      authFlows: {
        userPassword: true,
        userSrp: true,
        custom: true,
        adminUserPassword: true,
      },
      generateSecret: false, // Mobile apps don't need secret
      preventUserExistenceErrors: true,
      accessTokenValidity: cdk.Duration.hours(1),
      idTokenValidity: cdk.Duration.hours(1),
      refreshTokenValidity: cdk.Duration.days(30),
    });

    // API Gateway Authorizer using Cognito
    const authorizer = new apigateway.CognitoUserPoolsAuthorizer(this, 'CognitoAuthorizer', {
      cognitoUserPools: [userPool],
      authorizerName: `${config.environment}-companycam-authorizer`,
    });

    // ========================================
    // MINIMAL VPC - Just for RDS (no NAT gateways!)
    // ========================================
    const vpc = new ec2.Vpc(this, 'VPC', {
      maxAzs: 2,
      natGateways: 0,
      subnetConfiguration: [
        {
          name: 'Public',
          subnetType: ec2.SubnetType.PUBLIC,
          cidrMask: 24,
        },
      ],
    });

    // ========================================
    // RDS POSTGRES - Publicly accessible, simple setup
    // ========================================
    const dbSecret = new secretsmanager.Secret(this, 'DBSecret', {
      secretName: `${config.environment}/companycam/db-credentials`,
      generateSecretString: {
        secretStringTemplate: JSON.stringify({ username: 'dbadmin' }),
        generateStringKey: 'password',
        excludePunctuation: true,
        passwordLength: 32,
      },
    });

    // Simple database - publicly accessible, no VPC complexity
    const database = new rds.DatabaseInstance(this, 'Database', {
      instanceIdentifier: `${config.environment}-companycam-db`,
      engine: rds.DatabaseInstanceEngine.postgres({ version: rds.PostgresEngineVersion.VER_15 }),
      instanceType: ec2.InstanceType.of(ec2.InstanceClass.T3, ec2.InstanceSize.MICRO),
      credentials: rds.Credentials.fromSecret(dbSecret),
      databaseName: 'companycam',
      vpc,
      vpcSubnets: { subnetType: ec2.SubnetType.PUBLIC },
      allocatedStorage: 20,
      maxAllocatedStorage: 100,
      publiclyAccessible: true,
      deletionProtection: false,
      removalPolicy: cdk.RemovalPolicy.DESTROY,
      backupRetention: cdk.Duration.days(7),
    });

    // Allow access from anywhere (secured by password)
    database.connections.allowFromAnyIpv4(ec2.Port.tcp(5432), 'Allow Postgres from anywhere');

    // ========================================
    // LAMBDA FUNCTIONS - No VPC, simple setup
    // ========================================
    const lambdaRole = new iam.Role(this, 'LambdaRole', {
      assumedBy: new iam.ServicePrincipal('lambda.amazonaws.com'),
      managedPolicies: [
        iam.ManagedPolicy.fromAwsManagedPolicyName('service-role/AWSLambdaBasicExecutionRole'),
      ],
    });

    // Grant S3 access
    photosBucket.grantReadWrite(lambdaRole);
    videosBucket.grantReadWrite(lambdaRole);
    reportsBucket.grantReadWrite(lambdaRole);

    // Grant secrets access
    dbSecret.grantRead(lambdaRole);

    // Grant Lambda invoke permissions (for upload triggering analyze)
    lambdaRole.addToPrincipalPolicy(new iam.PolicyStatement({
      effect: iam.Effect.ALLOW,
      actions: ['lambda:InvokeFunction'],
      resources: [`arn:aws:lambda:${this.region}:${this.account}:function:${config.environment}-photos-analyze`],
    }));

    // Common Lambda environment
    const lambdaEnvironment = {
      ENVIRONMENT: config.environment,
      PHOTOS_BUCKET: photosBucket.bucketName,
      VIDEOS_BUCKET: videosBucket.bucketName,
      REPORTS_BUCKET: reportsBucket.bucketName,
      DATABASE_SECRET_ARN: dbSecret.secretArn,
      DB_HOST: database.dbInstanceEndpointAddress,
      DB_PORT: database.dbInstanceEndpointPort,
      DB_NAME: 'companycam',
      COGNITO_USER_POOL_ID: userPool.userPoolId,
      COGNITO_CLIENT_ID: userPoolClient.userPoolClientId,
    };

    // Common Lambda props - NO VPC!
    const commonLambdaProps = {
      runtime: lambda.Runtime.NODEJS_18_X,
      memorySize: 512,
      timeout: cdk.Duration.seconds(30),
      environment: lambdaEnvironment,
      role: lambdaRole,
      bundling: {
        externalModules: [
          'aws-sdk',
          'pg-native', // Optional C++ addon, not needed
          'mock-aws-s3', // Test dependency, not needed at runtime
          'nock', // Test dependency, not needed at runtime
        ],
        loader: {
          '.html': 'text', // Handle HTML files as text
        },
      },
    };

    // Create Lambda functions
    const authLoginFunction = new nodejs.NodejsFunction(this, 'AuthLogin', {
      ...commonLambdaProps,
      functionName: `${config.environment}-auth-login`,
      entry: path.join(__dirname, '../../src/functions/auth/login.ts'),
    });

    const authRegisterFunction = new nodejs.NodejsFunction(this, 'AuthRegister', {
      ...commonLambdaProps,
      functionName: `${config.environment}-auth-register`,
      entry: path.join(__dirname, '../../src/functions/auth/register.ts'),
    });

    const authRefreshFunction = new nodejs.NodejsFunction(this, 'AuthRefresh', {
      ...commonLambdaProps,
      functionName: `${config.environment}-auth-refresh`,
      entry: path.join(__dirname, '../../src/functions/auth/refresh.ts'),
    });

    const projectsCreateFunction = new nodejs.NodejsFunction(this, 'ProjectsCreate', {
      ...commonLambdaProps,
      functionName: `${config.environment}-projects-create`,
      entry: path.join(__dirname, '../../src/functions/projects/create.ts'),
    });

    const projectsListFunction = new nodejs.NodejsFunction(this, 'ProjectsList', {
      ...commonLambdaProps,
      functionName: `${config.environment}-projects-list`,
      entry: path.join(__dirname, '../../src/functions/projects/list.ts'),
    });

    const projectsGetFunction = new nodejs.NodejsFunction(this, 'ProjectsGet', {
      ...commonLambdaProps,
      functionName: `${config.environment}-projects-get`,
      entry: path.join(__dirname, '../../src/functions/projects/get.ts'),
    });

    const projectsUpdateFunction = new nodejs.NodejsFunction(this, 'ProjectsUpdate', {
      ...commonLambdaProps,
      functionName: `${config.environment}-projects-update`,
      entry: path.join(__dirname, '../../src/functions/projects/update.ts'),
    });

    const projectsDeleteFunction = new nodejs.NodejsFunction(this, 'ProjectsDelete', {
      ...commonLambdaProps,
      functionName: `${config.environment}-projects-delete`,
      entry: path.join(__dirname, '../../src/functions/projects/delete.ts'),
    });

    const photosUploadFunction = new nodejs.NodejsFunction(this, 'PhotosUpload', {
      ...commonLambdaProps,
      functionName: `${config.environment}-photos-upload`,
      entry: path.join(__dirname, '../../src/functions/photos/upload.ts'),
    });

    const photosListFunction = new nodejs.NodejsFunction(this, 'PhotosList', {
      ...commonLambdaProps,
      functionName: `${config.environment}-photos-list`,
      entry: path.join(__dirname, '../../src/functions/photos/list.ts'),
    });

    const photosGetFunction = new nodejs.NodejsFunction(this, 'PhotosGet', {
      ...commonLambdaProps,
      functionName: `${config.environment}-photos-get`,
      entry: path.join(__dirname, '../../src/functions/photos/get.ts'),
    });

    const photosDeleteFunction = new nodejs.NodejsFunction(this, 'PhotosDelete', {
      ...commonLambdaProps,
      functionName: `${config.environment}-photos-delete`,
      entry: path.join(__dirname, '../../src/functions/photos/delete.ts'),
    });

    // Checklist Lambda functions
    const checklistsListFunction = new nodejs.NodejsFunction(this, 'ChecklistsList', {
      ...commonLambdaProps,
      functionName: `${config.environment}-checklists-list`,
      entry: path.join(__dirname, '../../src/functions/checklists/list.ts'),
    });

    const checklistsGetFunction = new nodejs.NodejsFunction(this, 'ChecklistsGet', {
      ...commonLambdaProps,
      functionName: `${config.environment}-checklists-get`,
      entry: path.join(__dirname, '../../src/functions/checklists/get.ts'),
    });

    const checklistsCreateFunction = new nodejs.NodejsFunction(this, 'ChecklistsCreate', {
      ...commonLambdaProps,
      functionName: `${config.environment}-checklists-create`,
      entry: path.join(__dirname, '../../src/functions/checklists/create-new.ts'),
    });

    const checklistsUpdateFunction = new nodejs.NodejsFunction(this, 'ChecklistsUpdate', {
      ...commonLambdaProps,
      functionName: `${config.environment}-checklists-update`,
      entry: path.join(__dirname, '../../src/functions/checklists/update-new.ts'),
    });

    const checklistsDeleteFunction = new nodejs.NodejsFunction(this, 'ChecklistsDelete', {
      ...commonLambdaProps,
      functionName: `${config.environment}-checklists-delete`,
      entry: path.join(__dirname, '../../src/functions/checklists/delete.ts'),
    });

    // Checklist Item Lambda functions
    const checklistItemsCreateFunction = new nodejs.NodejsFunction(this, 'ChecklistItemsCreate', {
      ...commonLambdaProps,
      functionName: `${config.environment}-checklist-items-create`,
      entry: path.join(__dirname, '../../src/functions/checklist-items/create.ts'),
    });

    const checklistItemsUpdateFunction = new nodejs.NodejsFunction(this, 'ChecklistItemsUpdate', {
      ...commonLambdaProps,
      functionName: `${config.environment}-checklist-items-update`,
      entry: path.join(__dirname, '../../src/functions/checklist-items/update.ts'),
    });

    const checklistItemsCompleteFunction = new nodejs.NodejsFunction(this, 'ChecklistItemsComplete', {
      ...commonLambdaProps,
      functionName: `${config.environment}-checklist-items-complete`,
      entry: path.join(__dirname, '../../src/functions/checklist-items/complete.ts'),
    });

    const checklistItemsDeleteFunction = new nodejs.NodejsFunction(this, 'ChecklistItemsDelete', {
      ...commonLambdaProps,
      functionName: `${config.environment}-checklist-items-delete`,
      entry: path.join(__dirname, '../../src/functions/checklist-items/delete.ts'),
    });

    const checklistItemsReorderFunction = new nodejs.NodejsFunction(this, 'ChecklistItemsReorder', {
      ...commonLambdaProps,
      functionName: `${config.environment}-checklist-items-reorder`,
      entry: path.join(__dirname, '../../src/functions/checklist-items/reorder.ts'),
    });

    const voiceParseProjectFormFunction = new nodejs.NodejsFunction(this, 'VoiceParseProjectForm', {
      ...commonLambdaProps,
      functionName: `${config.environment}-voice-parse-project-form`,
      entry: path.join(__dirname, '../../src/functions/voice/parse-project-form.ts'),
      timeout: cdk.Duration.seconds(60), // Longer timeout for AI processing
      environment: {
        ...commonLambdaProps.environment,
        ...(process.env.OPENAI_API_KEY && { OPENAI_API_KEY: process.env.OPENAI_API_KEY }),
      },
    });

    const voiceParseProjectFormChunkFunction = new nodejs.NodejsFunction(this, 'VoiceParseProjectFormChunk', {
      ...commonLambdaProps,
      functionName: `${config.environment}-voice-parse-project-form-chunk`,
      entry: path.join(__dirname, '../../src/functions/voice/parse-project-form-chunk.ts'),
      timeout: cdk.Duration.seconds(30), // Shorter timeout for chunks
      environment: {
        ...commonLambdaProps.environment,
        ...(process.env.OPENAI_API_KEY && { OPENAI_API_KEY: process.env.OPENAI_API_KEY }),
      },
    });

    const photosAnalyzeFunction = new nodejs.NodejsFunction(this, 'PhotosAnalyze', {
      ...commonLambdaProps,
      functionName: `${config.environment}-photos-analyze`,
      entry: path.join(__dirname, '../../src/functions/photos/analyze.ts'),
      timeout: cdk.Duration.seconds(60), // Longer timeout for AI analysis
      memorySize: 1024, // More memory for image processing
      environment: {
        ...commonLambdaProps.environment,
        ...(process.env.ROBOFLOW_API_KEY && { ROBOFLOW_API_KEY: process.env.ROBOFLOW_API_KEY }),
        ...(process.env.ROBOFLOW_MODEL_ID && { ROBOFLOW_MODEL_ID: process.env.ROBOFLOW_MODEL_ID }),
      },
    });

    const audioTranscribeFunction = new nodejs.NodejsFunction(this, 'AudioTranscribe', {
      ...commonLambdaProps,
      functionName: `${config.environment}-audio-transcribe`,
      entry: path.join(__dirname, '../../src/functions/audio/transcribe.ts'),
      timeout: cdk.Duration.seconds(60), // Longer timeout for audio transcription and AI processing
      memorySize: 1024, // More memory for audio processing
      environment: {
        ...commonLambdaProps.environment,
        ...(process.env.OPENAI_API_KEY && { OPENAI_API_KEY: process.env.OPENAI_API_KEY }),
      },
    });

    const adminRunMigrationFunction = new nodejs.NodejsFunction(this, 'AdminRunMigration', {
      ...commonLambdaProps,
      functionName: `${config.environment}-admin-run-migration`,
      entry: path.join(__dirname, '../../src/functions/admin/run-migration.ts'),
      timeout: cdk.Duration.seconds(30),
    });

    const photosUploadAndInferFunction = new nodejs.NodejsFunction(this, 'PhotosUploadAndInfer', {
      ...commonLambdaProps,
      functionName: `${config.environment}-photos-upload-and-infer`,
      entry: path.join(__dirname, '../../src/functions/photos/upload-and-infer.ts'),
      timeout: cdk.Duration.seconds(60), // Longer timeout for AI inference
      memorySize: 1024, // More memory for image processing
      environment: {
        ...commonLambdaProps.environment,
        ...(process.env.ROBOFLOW_API_KEY && { ROBOFLOW_API_KEY: process.env.ROBOFLOW_API_KEY }),
        ROBOFLOW_MODEL_ID: process.env.ROBOFLOW_MODEL_ID || 'ultra-roof-damage-detector-ipf3o/6',
      },
    });

    // Voice command parsing with OpenAI
    const voiceParseCommandsFunction = new nodejs.NodejsFunction(this, 'VoiceParseCommands', {
      ...commonLambdaProps,
      functionName: `${config.environment}-voice-parse-commands`,
      entry: path.join(__dirname, '../../src/functions/voice/parse-commands.ts'),
      timeout: cdk.Duration.seconds(30), // OpenAI can take a bit
      memorySize: 512,
    });

    // Grant access to OpenAI API key secret (assumes secret already exists in Secrets Manager)
    voiceParseCommandsFunction.addToRolePolicy(new iam.PolicyStatement({
      actions: ['secretsmanager:GetSecretValue'],
      resources: [`arn:aws:secretsmanager:${this.region}:${this.account}:secret:companycam/openai-api-key*`],
    }));

    // ========================================
    // API GATEWAY - Simple REST API
    // ========================================
    const api = new apigateway.RestApi(this, 'Api', {
      restApiName: `${config.environment}-companycam-api`,
      defaultCorsPreflightOptions: {
        allowOrigins: apigateway.Cors.ALL_ORIGINS,
        allowMethods: apigateway.Cors.ALL_METHODS,
      },
    });

    // API Routes
    const auth = api.root.addResource('auth');
    auth.addResource('login').addMethod('POST', new apigateway.LambdaIntegration(authLoginFunction));
    auth.addResource('register').addMethod('POST', new apigateway.LambdaIntegration(authRegisterFunction));
    auth.addResource('refresh').addMethod('POST', new apigateway.LambdaIntegration(authRefreshFunction));

    const projects = api.root.addResource('projects');
    projects.addMethod('GET', new apigateway.LambdaIntegration(projectsListFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });
    projects.addMethod('POST', new apigateway.LambdaIntegration(projectsCreateFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });
    const projectById = projects.addResource('{projectId}');
    projectById.addMethod('GET', new apigateway.LambdaIntegration(projectsGetFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });
    projectById.addMethod('PUT', new apigateway.LambdaIntegration(projectsUpdateFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });
    projectById.addMethod('DELETE', new apigateway.LambdaIntegration(projectsDeleteFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });

    // Project checklists endpoint
    const projectChecklists = projectById.addResource('checklists');
    projectChecklists.addMethod('GET', new apigateway.LambdaIntegration(checklistsListFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });
    projectChecklists.addMethod('POST', new apigateway.LambdaIntegration(checklistsCreateFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });

    const photos = api.root.addResource('photos');
    photos.addMethod('GET', new apigateway.LambdaIntegration(photosListFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });
    photos.addResource('upload').addMethod('POST', new apigateway.LambdaIntegration(photosUploadFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });
    photos.addResource('upload-and-infer').addMethod('POST', new apigateway.LambdaIntegration(photosUploadAndInferFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });
    photos.addResource('analyze').addMethod('POST', new apigateway.LambdaIntegration(photosAnalyzeFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });
    const photoById = photos.addResource('{id}');
    photoById.addMethod('GET', new apigateway.LambdaIntegration(photosGetFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });
    photoById.addMethod('DELETE', new apigateway.LambdaIntegration(photosDeleteFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });

    // Checklist endpoints
    const checklists = api.root.addResource('checklists');

    const checklistById = checklists.addResource('{id}');
    checklistById.addMethod('GET', new apigateway.LambdaIntegration(checklistsGetFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });
    checklistById.addMethod('PUT', new apigateway.LambdaIntegration(checklistsUpdateFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });
    checklistById.addMethod('DELETE', new apigateway.LambdaIntegration(checklistsDeleteFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });

    // Checklist items endpoints
    const checklistItemsResource = checklistById.addResource('items');
    checklistItemsResource.addMethod('POST', new apigateway.LambdaIntegration(checklistItemsCreateFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });

    const checklistItems = api.root.addResource('checklist-items');

    const checklistItemById = checklistItems.addResource('{id}');
    checklistItemById.addMethod('PUT', new apigateway.LambdaIntegration(checklistItemsUpdateFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });
    checklistItemById.addMethod('DELETE', new apigateway.LambdaIntegration(checklistItemsDeleteFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });

    const checklistItemComplete = checklistItemById.addResource('complete');
    checklistItemComplete.addMethod('POST', new apigateway.LambdaIntegration(checklistItemsCompleteFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });

    // Checklist item reorder endpoint
    const checklistItemReorder = checklistItems.addResource('reorder');
    checklistItemReorder.addMethod('POST', new apigateway.LambdaIntegration(checklistItemsReorderFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });

    const voice = api.root.addResource('voice');
    voice.addResource('parse-project-form').addMethod('POST', new apigateway.LambdaIntegration(voiceParseProjectFormFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });
    voice.addResource('parse-project-form-chunk').addMethod('POST', new apigateway.LambdaIntegration(voiceParseProjectFormChunkFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });
    voice.addResource('parse-commands').addMethod('POST', new apigateway.LambdaIntegration(voiceParseCommandsFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });

    const audio = api.root.addResource('audio');
    audio.addResource('transcribe').addMethod('POST', new apigateway.LambdaIntegration(audioTranscribeFunction), {
      authorizer,
      authorizationType: apigateway.AuthorizationType.COGNITO,
    });

    // Admin endpoints (for database migrations, etc.)
    const admin = api.root.addResource('admin');
    admin.addResource('run-migration').addMethod('POST', new apigateway.LambdaIntegration(adminRunMigrationFunction));

    // ========================================
    // OUTPUTS
    // ========================================
    new cdk.CfnOutput(this, 'ApiUrl', {
      value: api.url,
      description: 'API Gateway URL',
    });

    new cdk.CfnOutput(this, 'UserPoolId', {
      value: userPool.userPoolId,
      description: 'Cognito User Pool ID',
    });

    new cdk.CfnOutput(this, 'UserPoolClientId', {
      value: userPoolClient.userPoolClientId,
      description: 'Cognito User Pool Client ID',
    });

    new cdk.CfnOutput(this, 'DatabaseEndpoint', {
      value: database.dbInstanceEndpointAddress,
      description: 'RDS Endpoint',
    });

    new cdk.CfnOutput(this, 'DatabaseSecretArn', {
      value: dbSecret.secretArn,
      description: 'Database credentials secret ARN',
    });

    new cdk.CfnOutput(this, 'PhotosBucketOutput', {
      value: photosBucket.bucketName,
      description: 'Photos S3 bucket',
    });
  }
}
