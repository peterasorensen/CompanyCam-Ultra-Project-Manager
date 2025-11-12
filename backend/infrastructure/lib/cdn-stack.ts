import * as cdk from 'aws-cdk-lib';
import * as cloudfront from 'aws-cdk-lib/aws-cloudfront';
import * as origins from 'aws-cdk-lib/aws-cloudfront-origins';
import * as s3 from 'aws-cdk-lib/aws-s3';
import * as apigateway from 'aws-cdk-lib/aws-apigateway';
import * as wafv2 from 'aws-cdk-lib/aws-wafv2';
import { Construct } from 'constructs';

export interface CdnStackProps extends cdk.StackProps {
  config: any;
  photosBucket: s3.Bucket;
  videosBucket: s3.Bucket;
  reportsBucket: s3.Bucket;
  restApi: apigateway.RestApi;
}

export class CdnStack extends cdk.Stack {
  public readonly distribution: cloudfront.Distribution;

  constructor(scope: Construct, id: string, props: CdnStackProps) {
    super(scope, id, props);

    const { config, photosBucket, videosBucket, reportsBucket, restApi } = props;

    // Origin Access Identity for S3 buckets
    const photosOAI = new cloudfront.OriginAccessIdentity(this, 'PhotosOAI', {
      comment: `OAI for ${config.environment} photos bucket`,
    });

    const videosOAI = new cloudfront.OriginAccessIdentity(this, 'VideosOAI', {
      comment: `OAI for ${config.environment} videos bucket`,
    });

    const reportsOAI = new cloudfront.OriginAccessIdentity(this, 'ReportsOAI', {
      comment: `OAI for ${config.environment} reports bucket`,
    });

    // Grant CloudFront access to S3 buckets
    photosBucket.grantRead(photosOAI);
    videosBucket.grantRead(videosOAI);
    reportsBucket.grantRead(reportsOAI);

    // Cache policies
    const imageCachePolicy = new cloudfront.CachePolicy(this, 'ImageCachePolicy', {
      cachePolicyName: `${config.environment}-companycam-image-cache`,
      comment: 'Cache policy for images',
      defaultTtl: cdk.Duration.days(1),
      minTtl: cdk.Duration.seconds(config.cdn.minTtl),
      maxTtl: cdk.Duration.days(365),
      enableAcceptEncodingGzip: true,
      enableAcceptEncodingBrotli: true,
      headerBehavior: cloudfront.CacheHeaderBehavior.allowList('Accept', 'CloudFront-Is-Mobile-Viewer'),
      queryStringBehavior: cloudfront.CacheQueryStringBehavior.all(),
    });

    const videoCachePolicy = new cloudfront.CachePolicy(this, 'VideoCachePolicy', {
      cachePolicyName: `${config.environment}-companycam-video-cache`,
      comment: 'Cache policy for videos',
      defaultTtl: cdk.Duration.days(7),
      minTtl: cdk.Duration.seconds(config.cdn.minTtl),
      maxTtl: cdk.Duration.days(365),
      enableAcceptEncodingGzip: false,
      headerBehavior: cloudfront.CacheHeaderBehavior.allowList('Range'),
      queryStringBehavior: cloudfront.CacheQueryStringBehavior.all(),
    });

    const apiCachePolicy = new cloudfront.CachePolicy(this, 'ApiCachePolicy', {
      cachePolicyName: `${config.environment}-companycam-api-cache`,
      comment: 'Cache policy for API',
      defaultTtl: cdk.Duration.seconds(0),
      minTtl: cdk.Duration.seconds(0),
      maxTtl: cdk.Duration.seconds(60),
      enableAcceptEncodingGzip: true,
      enableAcceptEncodingBrotli: true,
      headerBehavior: cloudfront.CacheHeaderBehavior.allowList('Authorization', 'Content-Type'),
      queryStringBehavior: cloudfront.CacheQueryStringBehavior.all(),
      cookieBehavior: cloudfront.CacheCookieBehavior.all(),
    });

    // Origin request policies
    const apiOriginRequestPolicy = new cloudfront.OriginRequestPolicy(this, 'ApiOriginRequestPolicy', {
      originRequestPolicyName: `${config.environment}-companycam-api-origin-request`,
      comment: 'Origin request policy for API',
      headerBehavior: cloudfront.OriginRequestHeaderBehavior.allowList(
        'Authorization',
        'Content-Type',
        'Accept',
        'Referer',
        'User-Agent'
      ),
      queryStringBehavior: cloudfront.OriginRequestQueryStringBehavior.all(),
      cookieBehavior: cloudfront.OriginRequestCookieBehavior.all(),
    });

    // Response headers policy
    const responseHeadersPolicy = new cloudfront.ResponseHeadersPolicy(this, 'ResponseHeadersPolicy', {
      responseHeadersPolicyName: `${config.environment}-companycam-security-headers`,
      comment: 'Security headers policy',
      securityHeadersBehavior: {
        contentTypeOptions: { override: true },
        frameOptions: { frameOption: cloudfront.HeadersFrameOption.DENY, override: true },
        referrerPolicy: {
          referrerPolicy: cloudfront.HeadersReferrerPolicy.STRICT_ORIGIN_WHEN_CROSS_ORIGIN,
          override: true,
        },
        strictTransportSecurity: {
          accessControlMaxAge: cdk.Duration.seconds(31536000),
          includeSubdomains: true,
          preload: true,
          override: true,
        },
        xssProtection: { protection: true, modeBlock: true, override: true },
      },
      corsBehavior: {
        accessControlAllowOrigins: ['*'],
        accessControlAllowHeaders: ['*'],
        accessControlAllowMethods: ['GET', 'HEAD', 'OPTIONS', 'PUT', 'POST', 'DELETE'],
        accessControlAllowCredentials: false,
        originOverride: true,
      },
    });

    // WAF Web ACL for CloudFront
    const webAcl = new wafv2.CfnWebACL(this, 'WebACL', {
      name: `${config.environment}-companycam-cloudfront-waf`,
      scope: 'CLOUDFRONT',
      defaultAction: { allow: {} },
      visibilityConfig: {
        sampledRequestsEnabled: true,
        cloudWatchMetricsEnabled: true,
        metricName: `${config.environment}-companycam-waf`,
      },
      rules: [
        {
          name: 'RateLimitRule',
          priority: 1,
          action: { block: {} },
          statement: {
            rateBasedStatement: {
              limit: 2000,
              aggregateKeyType: 'IP',
            },
          },
          visibilityConfig: {
            sampledRequestsEnabled: true,
            cloudWatchMetricsEnabled: true,
            metricName: 'RateLimitRule',
          },
        },
        {
          name: 'AWSManagedRulesCommonRuleSet',
          priority: 2,
          overrideAction: { none: {} },
          statement: {
            managedRuleGroupStatement: {
              vendorName: 'AWS',
              name: 'AWSManagedRulesCommonRuleSet',
            },
          },
          visibilityConfig: {
            sampledRequestsEnabled: true,
            cloudWatchMetricsEnabled: true,
            metricName: 'AWSManagedRulesCommonRuleSet',
          },
        },
      ],
    });

    // CloudFront Distribution
    this.distribution = new cloudfront.Distribution(this, 'Distribution', {
      comment: `${config.environment} CompanyCam CDN`,
      priceClass: cloudfront.PriceClass[config.cdn.priceClass as keyof typeof cloudfront.PriceClass],
      enabled: true,
      httpVersion: cloudfront.HttpVersion.HTTP2_AND_3,
      webAclId: webAcl.attrArn,
      defaultBehavior: {
        origin: new origins.RestApiOrigin(restApi),
        cachePolicy: apiCachePolicy,
        originRequestPolicy: apiOriginRequestPolicy,
        responseHeadersPolicy,
        viewerProtocolPolicy: cloudfront.ViewerProtocolPolicy.REDIRECT_TO_HTTPS,
        allowedMethods: cloudfront.AllowedMethods.ALLOW_ALL,
        compress: true,
      },
      additionalBehaviors: {
        '/photos/*': {
          origin: new origins.S3Origin(photosBucket, {
            originAccessIdentity: photosOAI,
          }),
          cachePolicy: imageCachePolicy,
          responseHeadersPolicy,
          viewerProtocolPolicy: cloudfront.ViewerProtocolPolicy.REDIRECT_TO_HTTPS,
          allowedMethods: cloudfront.AllowedMethods.ALLOW_GET_HEAD_OPTIONS,
          compress: true,
        },
        '/videos/*': {
          origin: new origins.S3Origin(videosBucket, {
            originAccessIdentity: videosOAI,
          }),
          cachePolicy: videoCachePolicy,
          responseHeadersPolicy,
          viewerProtocolPolicy: cloudfront.ViewerProtocolPolicy.REDIRECT_TO_HTTPS,
          allowedMethods: cloudfront.AllowedMethods.ALLOW_GET_HEAD_OPTIONS,
          compress: false,
        },
        '/reports/*': {
          origin: new origins.S3Origin(reportsBucket, {
            originAccessIdentity: reportsOAI,
          }),
          cachePolicy: imageCachePolicy,
          responseHeadersPolicy,
          viewerProtocolPolicy: cloudfront.ViewerProtocolPolicy.REDIRECT_TO_HTTPS,
          allowedMethods: cloudfront.AllowedMethods.ALLOW_GET_HEAD_OPTIONS,
          compress: true,
        },
      },
      errorResponses: [
        {
          httpStatus: 403,
          responseHttpStatus: 404,
          responsePagePath: '/error.html',
          ttl: cdk.Duration.seconds(300),
        },
        {
          httpStatus: 404,
          responseHttpStatus: 404,
          responsePagePath: '/error.html',
          ttl: cdk.Duration.seconds(300),
        },
      ],
    });

    // Apply tags
    Object.entries(config.tags).forEach(([key, value]) => {
      cdk.Tags.of(this).add(key, value as string);
    });

    // Outputs
    new cdk.CfnOutput(this, 'DistributionId', {
      value: this.distribution.distributionId,
      description: 'CloudFront Distribution ID',
      exportName: `${config.environment}-distribution-id`,
    });

    new cdk.CfnOutput(this, 'DistributionDomainName', {
      value: this.distribution.distributionDomainName,
      description: 'CloudFront Distribution Domain Name',
      exportName: `${config.environment}-distribution-domain-name`,
    });
  }
}
