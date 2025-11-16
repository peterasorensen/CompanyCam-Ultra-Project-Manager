import * as cdk from 'aws-cdk-lib';
import * as ec2 from 'aws-cdk-lib/aws-ec2';
import * as ecs from 'aws-cdk-lib/aws-ecs';
import * as ecs_patterns from 'aws-cdk-lib/aws-ecs-patterns';
import * as logs from 'aws-cdk-lib/aws-logs';
import { Platform } from 'aws-cdk-lib/aws-ecr-assets';
import { Construct } from 'constructs';
import * as path from 'path';

export interface RelayServerStackProps {
  environment: string;
  vpc: ec2.IVpc;
}

export class RelayServerStack extends Construct {
  public readonly service: ecs_patterns.ApplicationLoadBalancedFargateService;
  public readonly serviceUrl: string;

  constructor(scope: Construct, id: string, props: RelayServerStackProps) {
    super(scope, id);

    const { environment, vpc } = props;

    // ========================================
    // ECS CLUSTER
    // ========================================
    const cluster = new ecs.Cluster(this, 'Cluster', {
      clusterName: `${environment}-relay-server`,
      vpc,
      containerInsights: true,
    });

    // ========================================
    // FARGATE SERVICE with APPLICATION LOAD BALANCER
    // ========================================
    this.service = new ecs_patterns.ApplicationLoadBalancedFargateService(this, 'Service', {
      cluster,
      serviceName: `${environment}-openai-relay`,
      cpu: 256, // 0.25 vCPU
      memoryLimitMiB: 512, // 512 MB
      desiredCount: 1,
      taskImageOptions: {
        image: ecs.ContainerImage.fromAsset(path.join(__dirname, '../../relay-server'), {
          platform: Platform.LINUX_AMD64, // Force x86_64 build for Fargate
        }),
        containerPort: 8080,
        environment: {
          PORT: '8080',
          NODE_ENV: 'production',
          OPENAI_API_KEY: process.env.OPENAI_API_KEY || 'placeholder',
        },
        logDriver: new ecs.AwsLogDriver({
          streamPrefix: 'relay-server',
          logRetention: logs.RetentionDays.ONE_WEEK,
        }),
      },
      publicLoadBalancer: true,
      listenerPort: 80,
      assignPublicIp: true, // Required to pull from ECR without NAT gateway
    });

    // Configure health check
    this.service.targetGroup.configureHealthCheck({
      path: '/health',
      interval: cdk.Duration.seconds(30),
      timeout: cdk.Duration.seconds(5),
      healthyThresholdCount: 2,
      unhealthyThresholdCount: 3,
    });

    // Allow WebSocket connections (sticky sessions not needed for stateless relay)
    this.service.targetGroup.setAttribute('deregistration_delay.timeout_seconds', '30');

    // Auto-scaling based on CPU
    const scaling = this.service.service.autoScaleTaskCount({
      minCapacity: 1,
      maxCapacity: 3,
    });

    scaling.scaleOnCpuUtilization('CpuScaling', {
      targetUtilizationPercent: 70,
      scaleInCooldown: cdk.Duration.seconds(60),
      scaleOutCooldown: cdk.Duration.seconds(60),
    });

    // Store the service URL
    this.serviceUrl = `ws://${this.service.loadBalancer.loadBalancerDnsName}`;

    // ========================================
    // OUTPUTS
    // ========================================
    new cdk.CfnOutput(this, 'RelayServerUrl', {
      value: this.serviceUrl,
      description: 'WebSocket Relay Server URL',
      exportName: `${environment}-RelayServerUrl`,
    });

    new cdk.CfnOutput(this, 'LoadBalancerDNS', {
      value: this.service.loadBalancer.loadBalancerDnsName,
      description: 'Load Balancer DNS Name',
      exportName: `${environment}-RelayServerLoadBalancerDNS`,
    });
  }
}
