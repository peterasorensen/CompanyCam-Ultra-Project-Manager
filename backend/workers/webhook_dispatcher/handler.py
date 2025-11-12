"""
Webhook Dispatcher Lambda Function
Sends webhooks to registered endpoints for various events.
"""
import hashlib
import hmac
import json
import os
import sys
import time
from typing import Any, Dict, List, Optional
from urllib.parse import urlparse

# Add shared directory to path
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "../../shared"))

from aws_clients import delete_sqs_message, send_sqs_message, get_secret
from db import execute_query, execute_insert_returning, execute_update
from logger import get_logger

import requests
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry

logger = get_logger(__name__)

# Environment variables
WEBHOOK_SECRET_NAME = os.getenv("WEBHOOK_SECRET_NAME", "companycam/webhook-secret")

# HTTP session with retries
session = None


def get_http_session() -> requests.Session:
    """Get configured HTTP session with retries."""
    global session

    if session is None:
        session = requests.Session()

        retry_strategy = Retry(
            total=3,
            backoff_factor=1,
            status_forcelist=[429, 500, 502, 503, 504],
            allowed_methods=["POST"]
        )

        adapter = HTTPAdapter(max_retries=retry_strategy)
        session.mount("http://", adapter)
        session.mount("https://", adapter)

    return session


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Process SQS messages for webhook dispatch.

    Args:
        event: SQS event
        context: Lambda context

    Returns:
        Response with processing status
    """
    logger.info("Webhook dispatcher started", extra={"event": event})

    processed_count = 0
    failed_count = 0

    try:
        for record in event.get("Records", []):
            try:
                process_webhook_dispatch(record)
                processed_count += 1

            except Exception as e:
                logger.error(
                    f"Failed to process webhook dispatch: {str(e)}",
                    extra={"record": record}
                )
                failed_count += 1

        logger.info(
            f"Webhook dispatch completed: {processed_count} succeeded, {failed_count} failed"
        )

        return {
            "statusCode": 200,
            "body": json.dumps({
                "processed": processed_count,
                "failed": failed_count
            })
        }

    except Exception as e:
        logger.error(f"Webhook dispatcher failed: {str(e)}")
        raise


def process_webhook_dispatch(record: Dict[str, Any]) -> None:
    """
    Process individual webhook dispatch request.

    Args:
        record: SQS message record
    """
    message_body = json.loads(record["body"])
    receipt_handle = record["receiptHandle"]

    event_type = message_body["event_type"]
    project_id = message_body.get("project_id")
    photo_id = message_body.get("photo_id")
    data = message_body.get("data", {})

    logger.info(f"Dispatching webhook for event: {event_type}")

    try:
        # Get registered webhooks for this event type
        webhooks = get_registered_webhooks(event_type, project_id)

        if not webhooks:
            logger.info(f"No webhooks registered for event: {event_type}")
        else:
            # Dispatch to each webhook endpoint
            for webhook in webhooks:
                try:
                    dispatch_webhook(
                        webhook=webhook,
                        event_type=event_type,
                        project_id=project_id,
                        photo_id=photo_id,
                        data=data
                    )
                except Exception as e:
                    logger.error(
                        f"Failed to dispatch webhook {webhook['id']}: {str(e)}",
                        extra={"webhook_id": webhook["id"]}
                    )
                    # Continue with other webhooks
                    continue

        # Delete message from queue
        queue_url = get_queue_url_from_arn(record["eventSourceARN"])
        delete_sqs_message(queue_url, receipt_handle)

    except Exception as e:
        logger.error(f"Webhook dispatch failed: {str(e)}")
        raise


def get_registered_webhooks(
    event_type: str,
    project_id: Optional[str]
) -> List[Dict[str, Any]]:
    """
    Get registered webhooks for event type.

    Args:
        event_type: Event type
        project_id: Project ID (optional)

    Returns:
        List of webhook configurations
    """
    # Get webhooks for specific project or global webhooks
    query = """
        SELECT id, url, secret, events, active, retry_config
        FROM webhooks
        WHERE active = TRUE
          AND (project_id = %s OR project_id IS NULL)
          AND %s = ANY(events)
        ORDER BY created_at ASC
    """

    webhooks = execute_query(query, (project_id, event_type))

    logger.info(f"Found {len(webhooks or [])} webhooks for event {event_type}")
    return webhooks or []


def dispatch_webhook(
    webhook: Dict[str, Any],
    event_type: str,
    project_id: Optional[str],
    photo_id: Optional[str],
    data: Dict[str, Any]
) -> None:
    """
    Dispatch webhook to endpoint.

    Args:
        webhook: Webhook configuration
        event_type: Event type
        project_id: Project ID
        photo_id: Photo ID
        data: Event data
    """
    webhook_id = webhook["id"]
    url = webhook["url"]
    secret = webhook.get("secret")

    logger.info(f"Dispatching webhook {webhook_id} to {url}")

    # Prepare payload
    payload = {
        "event": event_type,
        "timestamp": int(time.time()),
        "project_id": project_id,
        "photo_id": photo_id,
        "data": data
    }

    payload_json = json.dumps(payload)

    # Generate signature
    headers = {
        "Content-Type": "application/json",
        "User-Agent": "CompanyCam-Webhook/1.0",
        "X-CompanyCam-Event": event_type,
    }

    if secret:
        signature = generate_signature(payload_json, secret)
        headers["X-CompanyCam-Signature"] = signature

    # Get retry configuration
    retry_config = webhook.get("retry_config") or {}
    max_retries = retry_config.get("max_attempts", 3)
    timeout = retry_config.get("timeout", 30)

    # Send webhook
    attempt = 0
    last_error = None

    while attempt < max_retries:
        attempt += 1

        try:
            logger.info(
                f"Sending webhook attempt {attempt}/{max_retries}",
                extra={"webhook_id": webhook_id, "url": url}
            )

            response = get_http_session().post(
                url,
                data=payload_json,
                headers=headers,
                timeout=timeout
            )

            # Check response status
            if response.status_code >= 200 and response.status_code < 300:
                logger.info(
                    f"Webhook delivered successfully",
                    extra={
                        "webhook_id": webhook_id,
                        "status_code": response.status_code,
                        "attempt": attempt
                    }
                )

                # Record successful delivery
                record_webhook_delivery(
                    webhook_id=webhook_id,
                    event_type=event_type,
                    status="success",
                    status_code=response.status_code,
                    attempts=attempt,
                    response_body=response.text[:1000]
                )

                return

            else:
                last_error = f"HTTP {response.status_code}: {response.text[:200]}"
                logger.warning(
                    f"Webhook delivery failed with status {response.status_code}",
                    extra={"webhook_id": webhook_id, "attempt": attempt}
                )

        except requests.exceptions.Timeout:
            last_error = "Request timeout"
            logger.warning(
                f"Webhook request timeout",
                extra={"webhook_id": webhook_id, "attempt": attempt}
            )

        except requests.exceptions.RequestException as e:
            last_error = str(e)
            logger.warning(
                f"Webhook request failed: {str(e)}",
                extra={"webhook_id": webhook_id, "attempt": attempt}
            )

        # Wait before retry (exponential backoff)
        if attempt < max_retries:
            wait_time = min(2 ** attempt, 30)
            time.sleep(wait_time)

    # All attempts failed
    logger.error(
        f"Webhook delivery failed after {max_retries} attempts",
        extra={"webhook_id": webhook_id, "error": last_error}
    )

    # Record failed delivery
    record_webhook_delivery(
        webhook_id=webhook_id,
        event_type=event_type,
        status="failed",
        status_code=None,
        attempts=max_retries,
        error=last_error
    )

    # Optionally disable webhook after too many failures
    failure_count = get_webhook_failure_count(webhook_id)
    if failure_count >= 10:
        logger.warning(f"Disabling webhook {webhook_id} after {failure_count} failures")
        disable_webhook(webhook_id)


def generate_signature(payload: str, secret: str) -> str:
    """
    Generate HMAC signature for webhook payload.

    Args:
        payload: Payload string
        secret: Webhook secret

    Returns:
        Hex-encoded signature
    """
    signature = hmac.new(
        secret.encode("utf-8"),
        payload.encode("utf-8"),
        hashlib.sha256
    ).hexdigest()

    return f"sha256={signature}"


def record_webhook_delivery(
    webhook_id: str,
    event_type: str,
    status: str,
    status_code: Optional[int],
    attempts: int,
    response_body: Optional[str] = None,
    error: Optional[str] = None
) -> None:
    """
    Record webhook delivery attempt.

    Args:
        webhook_id: Webhook ID
        event_type: Event type
        status: Delivery status (success/failed)
        status_code: HTTP status code
        attempts: Number of attempts
        response_body: Response body
        error: Error message
    """
    query = """
        INSERT INTO webhook_deliveries (
            webhook_id, event_type, status, status_code,
            attempts, response_body, error, created_at
        )
        VALUES (%s, %s, %s, %s, %s, %s, %s, NOW())
    """

    params = (
        webhook_id,
        event_type,
        status,
        status_code,
        attempts,
        response_body,
        error
    )

    execute_insert_returning(query, params)


def get_webhook_failure_count(webhook_id: str) -> int:
    """
    Get recent failure count for webhook.

    Args:
        webhook_id: Webhook ID

    Returns:
        Number of recent failures
    """
    query = """
        SELECT COUNT(*) as failure_count
        FROM webhook_deliveries
        WHERE webhook_id = %s
          AND status = 'failed'
          AND created_at > NOW() - INTERVAL '24 hours'
    """

    result = execute_query(query, (webhook_id,), fetch_one=True)
    return result["failure_count"] if result else 0


def disable_webhook(webhook_id: str) -> None:
    """
    Disable webhook after repeated failures.

    Args:
        webhook_id: Webhook ID
    """
    execute_update(
        """
        UPDATE webhooks
        SET active = FALSE, updated_at = NOW()
        WHERE id = %s
        """,
        (webhook_id,)
    )

    logger.info(f"Disabled webhook {webhook_id}")


def get_queue_url_from_arn(arn: str) -> str:
    """
    Extract queue URL from ARN.

    Args:
        arn: SQS queue ARN

    Returns:
        Queue URL
    """
    parts = arn.split(":")
    region = parts[3]
    account_id = parts[4]
    queue_name = parts[5]

    return f"https://sqs.{region}.amazonaws.com/{account_id}/{queue_name}"
