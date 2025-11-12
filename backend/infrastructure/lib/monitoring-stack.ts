import * as cdk from 'aws-cdk-lib';
import * as cloudwatch from 'aws-cdk-lib/aws-cloudwatch';
import * as sns from 'aws-cdk-lib/aws-sns';
import * as subscriptions from 'aws-cdk-lib/aws-sns-subscriptions';
import * as cloudwatch_actions from 'aws-cdk-lib/aws-cloudwatch-actions';
import * as lambda from 'aws-cdk-lib/aws-lambda';
import * as rds from 'aws-cdk-lib/aws-rds';
import * as apigateway from 'aws-cdk-lib/aws-apigateway';
import * as sqs from 'aws-cdk-lib/aws-sqs';
import { Construct } from 'constructs';

export interface MonitoringStackProps extends cdk.StackProps {
  config: any;
  database?: rds.DatabaseInstance;
  restApi?: apigateway.RestApi;
  photoProcessingQueue?: sqs.Queue;
  videoProcessingQueue?: sqs.Queue;
  reportGenerationQueue?: sqs.Queue;
  notificationQueue?: sqs.Queue;
}

export class MonitoringStack extends cdk.Stack {
  public readonly alarmTopic: sns.Topic;
  public readonly dashboard: cloudwatch.Dashboard;

  constructor(scope: Construct, id: string, props: MonitoringStackProps) {
    super(scope, id, props);

    const { config, database, restApi, photoProcessingQueue, videoProcessingQueue, reportGenerationQueue, notificationQueue } = props;

    // SNS Topic for alarms
    this.alarmTopic = new sns.Topic(this, 'AlarmTopic', {
      topicName: `${config.environment}-companycam-alarms`,
      displayName: 'CompanyCam Alarms',
    });

    // Subscribe email to alarm topic
    this.alarmTopic.addSubscription(
      new subscriptions.EmailSubscription(config.monitoring.alarmEmail)
    );

    // CloudWatch Dashboard
    this.dashboard = new cloudwatch.Dashboard(this, 'Dashboard', {
      dashboardName: `${config.environment}-companycam-dashboard`,
    });

    // API Gateway Metrics and Alarms
    if (restApi) {
      const apiErrorMetric = new cloudwatch.Metric({
        namespace: 'AWS/ApiGateway',
        metricName: '5XXError',
        dimensionsMap: {
          ApiName: restApi.restApiName,
        },
        statistic: 'Sum',
        period: cdk.Duration.minutes(5),
      });

      const apiErrorAlarm = new cloudwatch.Alarm(this, 'ApiErrorAlarm', {
        alarmName: `${config.environment}-companycam-api-errors`,
        metric: apiErrorMetric,
        threshold: config.monitoring.errorRateThreshold,
        evaluationPeriods: 2,
        comparisonOperator: cloudwatch.ComparisonOperator.GREATER_THAN_THRESHOLD,
        treatMissingData: cloudwatch.TreatMissingData.NOT_BREACHING,
      });

      apiErrorAlarm.addAlarmAction(new cloudwatch_actions.SnsAction(this.alarmTopic));

      const apiLatencyMetric = new cloudwatch.Metric({
        namespace: 'AWS/ApiGateway',
        metricName: 'Latency',
        dimensionsMap: {
          ApiName: restApi.restApiName,
        },
        statistic: 'Average',
        period: cdk.Duration.minutes(5),
      });

      const apiLatencyAlarm = new cloudwatch.Alarm(this, 'ApiLatencyAlarm', {
        alarmName: `${config.environment}-companycam-api-latency`,
        metric: apiLatencyMetric,
        threshold: config.monitoring.latencyThreshold,
        evaluationPeriods: 3,
        comparisonOperator: cloudwatch.ComparisonOperator.GREATER_THAN_THRESHOLD,
        treatMissingData: cloudwatch.TreatMissingData.NOT_BREACHING,
      });

      apiLatencyAlarm.addAlarmAction(new cloudwatch_actions.SnsAction(this.alarmTopic));

      // Add API Gateway metrics to dashboard
      this.dashboard.addWidgets(
        new cloudwatch.GraphWidget({
          title: 'API Gateway - Requests',
          left: [
            new cloudwatch.Metric({
              namespace: 'AWS/ApiGateway',
              metricName: 'Count',
              dimensionsMap: { ApiName: restApi.restApiName },
              statistic: 'Sum',
            }),
          ],
        }),
        new cloudwatch.GraphWidget({
          title: 'API Gateway - Errors',
          left: [
            apiErrorMetric,
            new cloudwatch.Metric({
              namespace: 'AWS/ApiGateway',
              metricName: '4XXError',
              dimensionsMap: { ApiName: restApi.restApiName },
              statistic: 'Sum',
            }),
          ],
        }),
        new cloudwatch.GraphWidget({
          title: 'API Gateway - Latency',
          left: [apiLatencyMetric],
        })
      );
    }

    // Database Metrics and Alarms
    if (database) {
      const dbCpuMetric = new cloudwatch.Metric({
        namespace: 'AWS/RDS',
        metricName: 'CPUUtilization',
        dimensionsMap: {
          DBInstanceIdentifier: database.instanceIdentifier,
        },
        statistic: 'Average',
        period: cdk.Duration.minutes(5),
      });

      const dbCpuAlarm = new cloudwatch.Alarm(this, 'DatabaseCpuAlarm', {
        alarmName: `${config.environment}-companycam-database-cpu`,
        metric: dbCpuMetric,
        threshold: 80,
        evaluationPeriods: 3,
        comparisonOperator: cloudwatch.ComparisonOperator.GREATER_THAN_THRESHOLD,
      });

      dbCpuAlarm.addAlarmAction(new cloudwatch_actions.SnsAction(this.alarmTopic));

      const dbConnectionsMetric = new cloudwatch.Metric({
        namespace: 'AWS/RDS',
        metricName: 'DatabaseConnections',
        dimensionsMap: {
          DBInstanceIdentifier: database.instanceIdentifier,
        },
        statistic: 'Average',
        period: cdk.Duration.minutes(5),
      });

      const dbConnectionsAlarm = new cloudwatch.Alarm(this, 'DatabaseConnectionsAlarm', {
        alarmName: `${config.environment}-companycam-database-connections`,
        metric: dbConnectionsMetric,
        threshold: 150,
        evaluationPeriods: 2,
        comparisonOperator: cloudwatch.ComparisonOperator.GREATER_THAN_THRESHOLD,
      });

      dbConnectionsAlarm.addAlarmAction(new cloudwatch_actions.SnsAction(this.alarmTopic));

      // Add database metrics to dashboard
      this.dashboard.addWidgets(
        new cloudwatch.GraphWidget({
          title: 'Database - CPU Utilization',
          left: [dbCpuMetric],
        }),
        new cloudwatch.GraphWidget({
          title: 'Database - Connections',
          left: [dbConnectionsMetric],
        }),
        new cloudwatch.GraphWidget({
          title: 'Database - Storage',
          left: [
            new cloudwatch.Metric({
              namespace: 'AWS/RDS',
              metricName: 'FreeStorageSpace',
              dimensionsMap: { DBInstanceIdentifier: database.instanceIdentifier },
              statistic: 'Average',
            }),
          ],
        })
      );
    }

    // SQS Queue Metrics and Alarms
    const queueConfig = [
      { queue: photoProcessingQueue, name: 'PhotoProcessing' },
      { queue: videoProcessingQueue, name: 'VideoProcessing' },
      { queue: reportGenerationQueue, name: 'ReportGeneration' },
      { queue: notificationQueue, name: 'Notification' },
    ];

    queueConfig.forEach(({ queue, name }) => {
      if (queue) {
        const queueDepthMetric = queue.metricApproximateNumberOfMessagesVisible({
          statistic: 'Average',
          period: cdk.Duration.minutes(5),
        });

        const queueDepthAlarm = new cloudwatch.Alarm(this, `${name}QueueDepthAlarm`, {
          alarmName: `${config.environment}-companycam-${name.toLowerCase()}-queue-depth`,
          metric: queueDepthMetric,
          threshold: 1000,
          evaluationPeriods: 2,
          comparisonOperator: cloudwatch.ComparisonOperator.GREATER_THAN_THRESHOLD,
        });

        queueDepthAlarm.addAlarmAction(new cloudwatch_actions.SnsAction(this.alarmTopic));

        const queueAgeMetric = queue.metricApproximateAgeOfOldestMessage({
          statistic: 'Maximum',
          period: cdk.Duration.minutes(5),
        });

        const queueAgeAlarm = new cloudwatch.Alarm(this, `${name}QueueAgeAlarm`, {
          alarmName: `${config.environment}-companycam-${name.toLowerCase()}-queue-age`,
          metric: queueAgeMetric,
          threshold: 600, // 10 minutes
          evaluationPeriods: 2,
          comparisonOperator: cloudwatch.ComparisonOperator.GREATER_THAN_THRESHOLD,
        });

        queueAgeAlarm.addAlarmAction(new cloudwatch_actions.SnsAction(this.alarmTopic));
      }
    });

    // Add SQS metrics to dashboard
    if (photoProcessingQueue || videoProcessingQueue || reportGenerationQueue || notificationQueue) {
      const queueWidgets: cloudwatch.IWidget[] = [];

      if (photoProcessingQueue) {
        queueWidgets.push(
          new cloudwatch.GraphWidget({
            title: 'Photo Processing Queue',
            left: [photoProcessingQueue.metricApproximateNumberOfMessagesVisible()],
          })
        );
      }

      if (videoProcessingQueue) {
        queueWidgets.push(
          new cloudwatch.GraphWidget({
            title: 'Video Processing Queue',
            left: [videoProcessingQueue.metricApproximateNumberOfMessagesVisible()],
          })
        );
      }

      if (reportGenerationQueue) {
        queueWidgets.push(
          new cloudwatch.GraphWidget({
            title: 'Report Generation Queue',
            left: [reportGenerationQueue.metricApproximateNumberOfMessagesVisible()],
          })
        );
      }

      if (notificationQueue) {
        queueWidgets.push(
          new cloudwatch.GraphWidget({
            title: 'Notification Queue',
            left: [notificationQueue.metricApproximateNumberOfMessagesVisible()],
          })
        );
      }

      this.dashboard.addWidgets(...queueWidgets);
    }

    // Apply tags
    Object.entries(config.tags).forEach(([key, value]) => {
      cdk.Tags.of(this).add(key, value as string);
    });

    // Outputs
    new cdk.CfnOutput(this, 'AlarmTopicArn', {
      value: this.alarmTopic.topicArn,
      description: 'SNS Topic ARN for alarms',
      exportName: `${config.environment}-alarm-topic-arn`,
    });

    new cdk.CfnOutput(this, 'DashboardUrl', {
      value: `https://console.aws.amazon.com/cloudwatch/home?region=${this.region}#dashboards:name=${this.dashboard.dashboardName}`,
      description: 'CloudWatch Dashboard URL',
      exportName: `${config.environment}-dashboard-url`,
    });
  }
}
