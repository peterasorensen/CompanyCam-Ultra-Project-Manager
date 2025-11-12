"""
AI Volume Estimator Lambda Function
Estimates volumes and measurements from photos using computer vision.
"""
import json
import os
import sys
import math
from typing import Any, Dict, List, Optional, Tuple

# Add shared directory to path
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "../../shared"))

from aws_clients import delete_sqs_message, send_sqs_message, get_secret, download_from_s3
from db import execute_insert_returning, execute_update
from logger import get_logger

import openai

logger = get_logger(__name__)

# Environment variables
WEBHOOK_QUEUE_URL = os.getenv("WEBHOOK_QUEUE_URL")
OPENAI_API_KEY_SECRET = os.getenv("OPENAI_API_KEY_SECRET", "companycam/openai-api-key")

# Initialize OpenAI client
openai_api_key = None


def get_openai_client():
    """Get initialized OpenAI client."""
    global openai_api_key

    if not openai_api_key:
        secret = get_secret(OPENAI_API_KEY_SECRET)
        openai_api_key = secret.get("api_key")

        if not openai_api_key:
            raise ValueError("OpenAI API key not found in secrets")

    openai.api_key = openai_api_key
    return openai


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Process SQS messages for volume estimation.

    Args:
        event: SQS event
        context: Lambda context

    Returns:
        Response with processing status
    """
    logger.info("Volume estimator started", extra={"event": event})

    get_openai_client()

    processed_count = 0
    failed_count = 0

    try:
        for record in event.get("Records", []):
            try:
                process_volume_estimation(record)
                processed_count += 1

            except Exception as e:
                logger.error(
                    f"Failed to process volume estimation: {str(e)}",
                    extra={"record": record}
                )
                failed_count += 1

        logger.info(
            f"Volume estimation completed: {processed_count} succeeded, {failed_count} failed"
        )

        return {
            "statusCode": 200,
            "body": json.dumps({
                "processed": processed_count,
                "failed": failed_count
            })
        }

    except Exception as e:
        logger.error(f"Volume estimator failed: {str(e)}")
        raise


def process_volume_estimation(record: Dict[str, Any]) -> None:
    """
    Process individual volume estimation request.

    Args:
        record: SQS message record
    """
    message_body = json.loads(record["body"])
    receipt_handle = record["receiptHandle"]

    photo_id = message_body["photo_id"]
    project_id = message_body["project_id"]
    s3_uri = message_body["s3_uri"]
    presigned_url = message_body["presigned_url"]

    logger.info(f"Estimating volumes for photo {photo_id}")

    try:
        # Estimate volumes using AI
        volume_results = estimate_volumes_with_ai(presigned_url)

        # Store results in database
        estimation_record = store_volume_estimation(
            photo_id=photo_id,
            project_id=project_id,
            results=volume_results
        )

        logger.info(
            f"Stored volume estimation for photo {photo_id}",
            extra={"estimation_id": estimation_record["id"]}
        )

        # Send webhook notification
        if WEBHOOK_QUEUE_URL:
            send_webhook_notification(
                event_type="volume_estimation_completed",
                photo_id=photo_id,
                project_id=project_id,
                data=estimation_record
            )

        # Delete message from queue
        queue_url = get_queue_url_from_arn(record["eventSourceARN"])
        delete_sqs_message(queue_url, receipt_handle)

    except Exception as e:
        logger.error(f"Volume estimation failed for photo {photo_id}: {str(e)}")
        raise


def estimate_volumes_with_ai(image_url: str) -> Dict[str, Any]:
    """
    Estimate volumes and measurements using AI vision.

    Args:
        image_url: URL of image to analyze

    Returns:
        Volume estimation results
    """
    logger.info("Calling OpenAI Vision API for volume estimation")

    prompt = """Analyze this construction photo and estimate measurements and volumes.

For any visible structures, materials, or areas, provide:
1. Dimensions (length, width, height) in feet
2. Area calculations (square feet)
3. Volume calculations (cubic feet or cubic yards)
4. Reference objects used for scale estimation
5. Confidence level for each measurement

Common items to measure:
- Roof areas and sections
- Walls and facades
- Floors and decks
- Material piles (debris, gravel, etc.)
- Damaged areas requiring replacement

Return the analysis in JSON format:
{
    "measurements": [
        {
            "item": "roof section",
            "dimensions": {"length_ft": 30, "width_ft": 20, "height_ft": 15},
            "area_sqft": 600,
            "volume_cuft": 9000,
            "volume_cuyd": 333.33,
            "confidence": 0.75,
            "reference_objects": ["door frame", "windows"]
        }
    ],
    "total_area_sqft": 600,
    "total_volume_cuft": 9000,
    "estimation_method": "reference-based",
    "confidence_score": 0.75,
    "notes": "Estimation based on standard door height"
}"""

    try:
        response = openai.ChatCompletion.create(
            model="gpt-4-vision-preview",
            messages=[
                {
                    "role": "user",
                    "content": [
                        {"type": "text", "text": prompt},
                        {"type": "image_url", "image_url": {"url": image_url}}
                    ]
                }
            ],
            max_tokens=1500,
            temperature=0.2
        )

        content = response.choices[0].message.content

        # Parse JSON from response
        try:
            if "```json" in content:
                json_str = content.split("```json")[1].split("```")[0].strip()
            elif "```" in content:
                json_str = content.split("```")[1].split("```")[0].strip()
            else:
                json_str = content.strip()

            results = json.loads(json_str)

            # Validate and normalize results
            results = normalize_volume_results(results)

        except json.JSONDecodeError:
            logger.warning("Failed to parse JSON from OpenAI response")
            results = {
                "measurements": [],
                "total_area_sqft": 0,
                "total_volume_cuft": 0,
                "confidence_score": 0.3,
                "notes": "Failed to extract structured measurements",
                "raw_response": content[:500]
            }

        logger.info("Volume estimation completed", extra={"results": results})
        return results

    except Exception as e:
        logger.error(f"OpenAI API call failed: {str(e)}")
        raise


def normalize_volume_results(results: Dict[str, Any]) -> Dict[str, Any]:
    """
    Normalize and validate volume estimation results.

    Args:
        results: Raw estimation results

    Returns:
        Normalized results
    """
    # Ensure required fields exist
    if "measurements" not in results:
        results["measurements"] = []

    # Calculate totals if missing
    if "total_area_sqft" not in results:
        total_area = sum(
            m.get("area_sqft", 0)
            for m in results["measurements"]
        )
        results["total_area_sqft"] = round(total_area, 2)

    if "total_volume_cuft" not in results:
        total_volume = sum(
            m.get("volume_cuft", 0)
            for m in results["measurements"]
        )
        results["total_volume_cuft"] = round(total_volume, 2)

    # Calculate cubic yards if not present
    if "total_volume_cuyd" not in results and results["total_volume_cuft"] > 0:
        results["total_volume_cuyd"] = round(results["total_volume_cuft"] / 27, 2)

    # Normalize each measurement
    for measurement in results["measurements"]:
        # Ensure confidence is between 0 and 1
        if "confidence" in measurement:
            measurement["confidence"] = max(0.0, min(1.0, measurement["confidence"]))

        # Calculate missing dimensions
        dims = measurement.get("dimensions", {})
        if "area_sqft" not in measurement and "length_ft" in dims and "width_ft" in dims:
            measurement["area_sqft"] = round(dims["length_ft"] * dims["width_ft"], 2)

        if "volume_cuft" not in measurement and measurement.get("area_sqft") and "height_ft" in dims:
            measurement["volume_cuft"] = round(measurement["area_sqft"] * dims["height_ft"], 2)

        if "volume_cuyd" not in measurement and measurement.get("volume_cuft"):
            measurement["volume_cuyd"] = round(measurement["volume_cuft"] / 27, 2)

    return results


def store_volume_estimation(
    photo_id: str,
    project_id: str,
    results: Dict[str, Any]
) -> Dict[str, Any]:
    """
    Store volume estimation results in database.

    Args:
        photo_id: Photo ID
        project_id: Project ID
        results: Estimation results

    Returns:
        Created estimation record
    """
    query = """
        INSERT INTO ai_volume_estimations (
            photo_id, project_id, measurements, total_area_sqft,
            total_volume_cuft, total_volume_cuyd, estimation_method,
            confidence_score, notes, raw_results, created_at
        )
        VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, NOW())
        RETURNING id, photo_id, project_id, total_area_sqft, total_volume_cuft,
                  total_volume_cuyd, confidence_score, created_at
    """

    params = (
        photo_id,
        project_id,
        json.dumps(results.get("measurements", [])),
        results.get("total_area_sqft", 0),
        results.get("total_volume_cuft", 0),
        results.get("total_volume_cuyd", 0),
        results.get("estimation_method", "ai-vision"),
        results.get("confidence_score", 0.5),
        results.get("notes"),
        json.dumps(results)
    )

    record = execute_insert_returning(query, params)

    # Update photo processing status
    execute_update(
        """
        UPDATE photos
        SET volume_estimation_completed = TRUE, updated_at = NOW()
        WHERE id = %s
        """,
        (photo_id,)
    )

    return record


def send_webhook_notification(
    event_type: str,
    photo_id: str,
    project_id: str,
    data: Dict[str, Any]
) -> None:
    """
    Send webhook notification for volume estimation completion.

    Args:
        event_type: Event type
        photo_id: Photo ID
        project_id: Project ID
        data: Event data
    """
    try:
        message = {
            "event_type": event_type,
            "photo_id": photo_id,
            "project_id": project_id,
            "data": data
        }

        send_sqs_message(WEBHOOK_QUEUE_URL, message)
        logger.info(f"Sent webhook notification for {event_type}")

    except Exception as e:
        logger.error(f"Failed to send webhook notification: {str(e)}")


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
