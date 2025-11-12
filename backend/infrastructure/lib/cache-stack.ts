import * as cdk from 'aws-cdk-lib';
import * as elasticache from 'aws-cdk-lib/aws-elasticache';
import * as ec2 from 'aws-cdk-lib/aws-ec2';
import * as ssm from 'aws-cdk-lib/aws-ssm';
import { Construct } from 'constructs';

export interface CacheStackProps extends cdk.StackProps {
  config: any;
  vpc: ec2.Vpc;
  cacheSecurityGroup: ec2.SecurityGroup;
}

export class CacheStack extends cdk.Stack {
  public readonly cacheCluster: elasticache.CfnCacheCluster;

  constructor(scope: Construct, id: string, props: CacheStackProps) {
    super(scope, id, props);

    const { config, vpc, cacheSecurityGroup } = props;

    // Subnet group for ElastiCache in private subnets
    const subnetGroup = new elasticache.CfnSubnetGroup(this, 'CacheSubnetGroup', {
      description: 'Subnet group for ElastiCache Redis',
      subnetIds: vpc.privateSubnets.map(subnet => subnet.subnetId),
      cacheSubnetGroupName: `${config.environment}-companycam-cache-subnet-group`,
    });

    // Parameter group for Redis optimization
    const parameterGroup = new elasticache.CfnParameterGroup(this, 'CacheParameterGroup', {
      cacheParameterGroupFamily: 'redis7',
      description: `Parameter group for ${config.environment} CompanyCam cache`,
      properties: {
        'maxmemory-policy': 'allkeys-lru',
        'timeout': '300',
        'tcp-keepalive': '300',
      },
    });

    // ElastiCache Redis cluster
    this.cacheCluster = new elasticache.CfnCacheCluster(this, 'CacheCluster', {
      clusterName: `${config.environment}-companycam-redis`,
      engine: 'redis',
      cacheNodeType: config.cache.nodeType,
      numCacheNodes: config.cache.numCacheNodes,
      port: 6379,
      vpcSecurityGroupIds: [cacheSecurityGroup.securityGroupId],
      cacheSubnetGroupName: subnetGroup.cacheSubnetGroupName,
      cacheParameterGroupName: parameterGroup.ref,
      engineVersion: '7.0',
      autoMinorVersionUpgrade: true,
      preferredMaintenanceWindow: 'sun:05:00-sun:06:00',
      snapshotRetentionLimit: config.environment === 'prod' ? 7 : 1,
      snapshotWindow: '02:00-03:00',
      notificationTopicArn: undefined,
      azMode: config.cache.numCacheNodes > 1 ? 'cross-az' : 'single-az',
      transitEncryptionEnabled: true,
      atRestEncryptionEnabled: true,
    });

    this.cacheCluster.addDependency(subnetGroup);

    // Store cache connection details in Parameter Store
    new ssm.StringParameter(this, 'CacheEndpointParameter', {
      parameterName: `/${config.environment}/companycam/cache/endpoint`,
      stringValue: this.cacheCluster.attrRedisEndpointAddress,
      description: 'Redis cache endpoint',
    });

    new ssm.StringParameter(this, 'CachePortParameter', {
      parameterName: `/${config.environment}/companycam/cache/port`,
      stringValue: this.cacheCluster.attrRedisEndpointPort,
      description: 'Redis cache port',
    });

    // Apply tags
    Object.entries(config.tags).forEach(([key, value]) => {
      cdk.Tags.of(this).add(key, value as string);
    });

    // Outputs
    new cdk.CfnOutput(this, 'CacheEndpoint', {
      value: this.cacheCluster.attrRedisEndpointAddress,
      description: 'Redis cache endpoint address',
      exportName: `${config.environment}-cache-endpoint`,
    });

    new cdk.CfnOutput(this, 'CachePort', {
      value: this.cacheCluster.attrRedisEndpointPort,
      description: 'Redis cache port',
      exportName: `${config.environment}-cache-port`,
    });
  }
}
