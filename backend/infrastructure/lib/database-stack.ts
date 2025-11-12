import * as cdk from 'aws-cdk-lib';
import * as rds from 'aws-cdk-lib/aws-rds';
import * as ec2 from 'aws-cdk-lib/aws-ec2';
import * as secretsmanager from 'aws-cdk-lib/aws-secretsmanager';
import * as ssm from 'aws-cdk-lib/aws-ssm';
import * as kms from 'aws-cdk-lib/aws-kms';
import { Construct } from 'constructs';

export interface DatabaseStackProps extends cdk.StackProps {
  config: any;
  vpc: ec2.Vpc;
  databaseSecurityGroup: ec2.SecurityGroup;
}

export class DatabaseStack extends cdk.Stack {
  public readonly database: rds.DatabaseInstance;
  public readonly databaseSecret: secretsmanager.Secret;

  constructor(scope: Construct, id: string, props: DatabaseStackProps) {
    super(scope, id, props);

    const { config, vpc, databaseSecurityGroup } = props;

    // KMS key for database encryption
    const kmsKey = new kms.Key(this, 'DatabaseEncryptionKey', {
      description: `KMS key for ${config.environment} CompanyCam database encryption`,
      enableKeyRotation: true,
      removalPolicy: config.environment === 'prod'
        ? cdk.RemovalPolicy.RETAIN
        : cdk.RemovalPolicy.DESTROY,
    });

    // Database credentials stored in Secrets Manager
    this.databaseSecret = new secretsmanager.Secret(this, 'DatabaseSecret', {
      secretName: `${config.environment}/companycam/database/credentials`,
      description: 'Database master credentials',
      generateSecretString: {
        secretStringTemplate: JSON.stringify({ username: 'dbadmin' }),
        generateStringKey: 'password',
        excludePunctuation: true,
        includeSpace: false,
        passwordLength: 32,
      },
      encryptionKey: kmsKey,
    });

    // Subnet group for RDS in isolated subnets
    const subnetGroup = new rds.SubnetGroup(this, 'DatabaseSubnetGroup', {
      description: 'Subnet group for RDS database',
      vpc,
      vpcSubnets: {
        subnetType: ec2.SubnetType.PRIVATE_ISOLATED,
      },
    });

    // Parameter group for PostgreSQL optimization
    const parameterGroup = new rds.ParameterGroup(this, 'DatabaseParameterGroup', {
      engine: rds.DatabaseInstanceEngine.postgres({
        version: rds.PostgresEngineVersion.VER_15_4,
      }),
      description: `Parameter group for ${config.environment} CompanyCam database`,
      parameters: {
        'shared_preload_libraries': 'pg_stat_statements',
        'log_statement': 'all',
        'log_duration': 'on',
        'log_min_duration_statement': '1000',
        'log_connections': 'on',
        'log_disconnections': 'on',
        'max_connections': '200',
      },
    });

    // RDS PostgreSQL instance
    this.database = new rds.DatabaseInstance(this, 'Database', {
      instanceIdentifier: `${config.environment}-companycam-db`,
      engine: rds.DatabaseInstanceEngine.postgres({
        version: rds.PostgresEngineVersion.VER_15_4,
      }),
      instanceType: ec2.InstanceType.of(
        ec2.InstanceClass.BURSTABLE3,
        ec2.InstanceSize.SMALL
      ),
      vpc,
      vpcSubnets: {
        subnetType: ec2.SubnetType.PRIVATE_ISOLATED,
      },
      securityGroups: [databaseSecurityGroup],
      subnetGroup,
      parameterGroup,
      credentials: rds.Credentials.fromSecret(this.databaseSecret),
      databaseName: config.database.databaseName,
      allocatedStorage: config.database.allocatedStorage,
      maxAllocatedStorage: config.database.maxAllocatedStorage,
      storageType: rds.StorageType.GP3,
      storageEncrypted: true,
      storageEncryptionKey: kmsKey,
      multiAz: config.database.multiAz,
      publiclyAccessible: false,
      deletionProtection: config.database.deletionProtection,
      backupRetention: cdk.Duration.days(config.database.backupRetention),
      preferredBackupWindow: '03:00-04:00',
      preferredMaintenanceWindow: 'sun:04:00-sun:05:00',
      enablePerformanceInsights: true,
      performanceInsightRetention: rds.PerformanceInsightRetention.DEFAULT,
      cloudwatchLogsExports: ['postgresql', 'upgrade'],
      cloudwatchLogsRetention: cdk.aws_logs.RetentionDays.ONE_MONTH,
      removalPolicy: config.environment === 'prod'
        ? cdk.RemovalPolicy.SNAPSHOT
        : cdk.RemovalPolicy.DESTROY,
    });

    // Store database connection details in Parameter Store
    new ssm.StringParameter(this, 'DatabaseHostParameter', {
      parameterName: `/${config.environment}/companycam/database/host`,
      stringValue: this.database.dbInstanceEndpointAddress,
      description: 'Database host endpoint',
    });

    new ssm.StringParameter(this, 'DatabasePortParameter', {
      parameterName: `/${config.environment}/companycam/database/port`,
      stringValue: this.database.dbInstanceEndpointPort,
      description: 'Database port',
    });

    new ssm.StringParameter(this, 'DatabaseNameParameter', {
      parameterName: `/${config.environment}/companycam/database/name`,
      stringValue: config.database.databaseName,
      description: 'Database name',
    });

    new ssm.StringParameter(this, 'DatabaseSecretArnParameter', {
      parameterName: `/${config.environment}/companycam/database/secret-arn`,
      stringValue: this.databaseSecret.secretArn,
      description: 'Database credentials secret ARN',
    });

    // Apply tags
    Object.entries(config.tags).forEach(([key, value]) => {
      cdk.Tags.of(this).add(key, value as string);
    });

    // Outputs
    new cdk.CfnOutput(this, 'DatabaseEndpoint', {
      value: this.database.dbInstanceEndpointAddress,
      description: 'Database endpoint address',
      exportName: `${config.environment}-database-endpoint`,
    });

    new cdk.CfnOutput(this, 'DatabaseSecretArn', {
      value: this.databaseSecret.secretArn,
      description: 'Database credentials secret ARN',
      exportName: `${config.environment}-database-secret-arn`,
    });

    new cdk.CfnOutput(this, 'DatabaseName', {
      value: config.database.databaseName,
      description: 'Database name',
      exportName: `${config.environment}-database-name`,
    });
  }
}
