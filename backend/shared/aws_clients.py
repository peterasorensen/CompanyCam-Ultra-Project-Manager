"""
AWS client initialization and management.
"""
import json
import os
from typing import Any, Dict, Optional

import boto3
from botocore.config import Config

from .logger import get_logger

logger = get_logger(__name__)


class AWSClients:
    """Singleton class for managing AWS service clients."""

    _instances: Dict[str, Any] = {}

    @classmethod
    def get_s3_client(cls):
        """Get or create S3 client."""
        if "s3" not in cls._instances:
            config = Config(
                retries={"max_attempts": 3, "mode": "adaptive"},
                signature_version="s3v4",
            )
            cls._instances["s3"] = boto3.client("s3", config=config)
            logger.info("Initialized S3 client")
        return cls._instances["s3"]

    @classmethod
    def get_sqs_client(cls):
        """Get or create SQS client."""
        if "sqs" not in cls._instances:
            config = Config(retries={"max_attempts": 3, "mode": "adaptive"})
            cls._instances["sqs"] = boto3.client("sqs", config=config)
            logger.info("Initialized SQS client")
        return cls._instances["sqs"]

    @classmethod
    def get_secrets_manager_client(cls):
        """Get or create Secrets Manager client."""
        if "secrets_manager" not in cls._instances:
            config = Config(retries={"max_attempts": 3, "mode": "adaptive"})
            cls._instances["secrets_manager"] = boto3.client(
                "secretsmanager", config=config
            )
            logger.info("Initialized Secrets Manager client")
        return cls._instances["secrets_manager"]

    @classmethod
    def get_sns_client(cls):
        """Get or create SNS client."""
        if "sns" not in cls._instances:
            config = Config(retries={"max_attempts": 3, "mode": "adaptive"})
            cls._instances["sns"] = boto3.client("sns", config=config)
            logger.info("Initialized SNS client")
        return cls._instances["sns"]


def get_secret(secret_name: str, region: Optional[str] = None) -> Dict[str, Any]:
    """
    Retrieve secret from AWS Secrets Manager.

    Args:
        secret_name: Name of the secret
        region: AWS region (defaults to env variable or us-east-1)

    Returns:
        Secret value as dictionary

    Raises:
        Exception: If secret cannot be retrieved
    """
    if not region:
        region = os.getenv("AWS_REGION", "us-east-1")

    client = AWSClients.get_secrets_manager_client()

    try:
        logger.info(f"Retrieving secret: {secret_name}")
        response = client.get_secret_value(SecretId=secret_name)

        if "SecretString" in response:
            return json.loads(response["SecretString"])
        else:
            raise ValueError(f"Secret {secret_name} is not a string secret")

    except Exception as e:
        logger.error(f"Failed to retrieve secret {secret_name}: {str(e)}")
        raise


def send_sqs_message(
    queue_url: str,
    message_body: Dict[str, Any],
    delay_seconds: int = 0,
    message_group_id: Optional[str] = None,
) -> str:
    """
    Send message to SQS queue.

    Args:
        queue_url: SQS queue URL
        message_body: Message body as dictionary
        delay_seconds: Delay before message becomes available (0-900)
        message_group_id: Message group ID for FIFO queues

    Returns:
        Message ID

    Raises:
        Exception: If message send fails
    """
    sqs = AWSClients.get_sqs_client()

    try:
        params = {
            "QueueUrl": queue_url,
            "MessageBody": json.dumps(message_body),
            "DelaySeconds": delay_seconds,
        }

        if message_group_id:
            params["MessageGroupId"] = message_group_id
            params["MessageDeduplicationId"] = str(hash(json.dumps(message_body)))

        response = sqs.send_message(**params)
        message_id = response["MessageId"]

        logger.info(f"Sent SQS message {message_id} to {queue_url}")
        return message_id

    except Exception as e:
        logger.error(f"Failed to send SQS message: {str(e)}")
        raise


def delete_sqs_message(queue_url: str, receipt_handle: str) -> None:
    """
    Delete message from SQS queue.

    Args:
        queue_url: SQS queue URL
        receipt_handle: Message receipt handle

    Raises:
        Exception: If message deletion fails
    """
    sqs = AWSClients.get_sqs_client()

    try:
        sqs.delete_message(QueueUrl=queue_url, ReceiptHandle=receipt_handle)
        logger.info(f"Deleted SQS message from {queue_url}")

    except Exception as e:
        logger.error(f"Failed to delete SQS message: {str(e)}")
        raise


def upload_to_s3(
    bucket: str,
    key: str,
    data: bytes,
    content_type: str = "application/octet-stream",
    metadata: Optional[Dict[str, str]] = None,
) -> str:
    """
    Upload data to S3.

    Args:
        bucket: S3 bucket name
        key: Object key
        data: Data to upload
        content_type: Content type
        metadata: Object metadata

    Returns:
        S3 URI of uploaded object

    Raises:
        Exception: If upload fails
    """
    s3 = AWSClients.get_s3_client()

    try:
        params = {
            "Bucket": bucket,
            "Key": key,
            "Body": data,
            "ContentType": content_type,
        }

        if metadata:
            params["Metadata"] = metadata

        s3.put_object(**params)
        s3_uri = f"s3://{bucket}/{key}"

        logger.info(f"Uploaded to S3: {s3_uri}")
        return s3_uri

    except Exception as e:
        logger.error(f"Failed to upload to S3: {str(e)}")
        raise


def download_from_s3(bucket: str, key: str) -> bytes:
    """
    Download data from S3.

    Args:
        bucket: S3 bucket name
        key: Object key

    Returns:
        Object data as bytes

    Raises:
        Exception: If download fails
    """
    s3 = AWSClients.get_s3_client()

    try:
        response = s3.get_object(Bucket=bucket, Key=key)
        data = response["Body"].read()

        logger.info(f"Downloaded from S3: s3://{bucket}/{key}")
        return data

    except Exception as e:
        logger.error(f"Failed to download from S3: {str(e)}")
        raise


def get_s3_presigned_url(
    bucket: str,
    key: str,
    expiration: int = 3600,
    method: str = "get_object",
) -> str:
    """
    Generate presigned URL for S3 object.

    Args:
        bucket: S3 bucket name
        key: Object key
        expiration: URL expiration in seconds
        method: S3 method (get_object or put_object)

    Returns:
        Presigned URL

    Raises:
        Exception: If URL generation fails
    """
    s3 = AWSClients.get_s3_client()

    try:
        url = s3.generate_presigned_url(
            method,
            Params={"Bucket": bucket, "Key": key},
            ExpiresIn=expiration,
        )

        logger.info(f"Generated presigned URL for s3://{bucket}/{key}")
        return url

    except Exception as e:
        logger.error(f"Failed to generate presigned URL: {str(e)}")
        raise
