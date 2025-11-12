"""
AI Damage Analyzer Lambda Function
Analyzes photos for damage using OpenAI Vision API.
"""
import json
import os
import sys
from typing import Any, Dict, List, Optional

# Add shared directory to path
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "../../shared"))

from aws_clients import delete_sqs_message, send_sqs_message, get_secret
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
    Process SQS messages for damage analysis.

    Args:
        event: SQS event
        context: Lambda context

    Returns:
        Response with processing status
    """
    logger.info("Damage analyzer started", extra={"event": event})

    get_openai_client()

    processed_count = 0
    failed_count = 0

    try:
        for record in event.get("Records", []):
            try:
                process_damage_analysis(record)
                processed_count += 1

            except Exception as e:
                logger.error(
                    f"Failed to process damage analysis: {str(e)}",
                    extra={"record": record}
                )
                failed_count += 1

        logger.info(
            f"Damage analysis completed: {processed_count} succeeded, {failed_count} failed"
        )

        return {
            "statusCode": 200,
            "body": json.dumps({
                "processed": processed_count,
                "failed": failed_count
            })
        }

    except Exception as e:
        logger.error(f"Damage analyzer failed: {str(e)}")
        raise


def process_damage_analysis(record: Dict[str, Any]) -> None:
    """
    Process individual damage analysis request.

    Args:
        record: SQS message record
    """
    message_body = json.loads(record["body"])
    receipt_handle = record["receiptHandle"]

    photo_id = message_body["photo_id"]
    project_id = message_body["project_id"]
    presigned_url = message_body["presigned_url"]

    logger.info(f"Analyzing damage for photo {photo_id}")

    try:
        # Analyze damage using OpenAI Vision
        damage_results = analyze_damage_with_openai(presigned_url)

        # Store results in database
        analysis_record = store_damage_analysis(
            photo_id=photo_id,
            project_id=project_id,
            results=damage_results
        )

        logger.info(
            f"Stored damage analysis for photo {photo_id}",
            extra={"analysis_id": analysis_record["id"]}
        )

        # Send webhook notification
        if WEBHOOK_QUEUE_URL:
            send_webhook_notification(
                event_type="damage_analysis_completed",
                photo_id=photo_id,
                project_id=project_id,
                data=analysis_record
            )

        # Delete message from queue
        queue_url = get_queue_url_from_arn(record["eventSourceARN"])
        delete_sqs_message(queue_url, receipt_handle)

    except Exception as e:
        logger.error(f"Damage analysis failed for photo {photo_id}: {str(e)}")
        # Don't delete message - let it retry or go to DLQ
        raise


def analyze_damage_with_openai(image_url: str) -> Dict[str, Any]:
    """
    Analyze image for damage using OpenAI Vision API.

    Args:
        image_url: URL of image to analyze

    Returns:
        Damage analysis results
    """
    logger.info("Calling OpenAI Vision API for damage analysis")

    prompt = """Analyze this construction/property photo for damage. Identify:

1. Types of damage present (water, structural, fire, etc.)
2. Severity level (minor, moderate, severe, critical)
3. Affected areas and materials
4. Estimated extent of damage (percentage if visible)
5. Urgent issues requiring immediate attention

Return the analysis in JSON format with the following structure:
{
    "damage_detected": true/false,
    "damage_types": ["type1", "type2"],
    "severity": "minor/moderate/severe/critical",
    "affected_areas": [{"area": "roof", "material": "shingles", "extent_percent": 30}],
    "urgent_issues": ["issue1", "issue2"],
    "confidence_score": 0.0-1.0,
    "summary": "Brief summary of damage"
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
            max_tokens=1000,
            temperature=0.2
        )

        content = response.choices[0].message.content

        # Parse JSON from response
        try:
            # Try to extract JSON from markdown code blocks
            if "```json" in content:
                json_str = content.split("```json")[1].split("```")[0].strip()
            elif "```" in content:
                json_str = content.split("```")[1].split("```")[0].strip()
            else:
                json_str = content.strip()

            results = json.loads(json_str)

        except json.JSONDecodeError:
            logger.warning("Failed to parse JSON from OpenAI response, using raw text")
            results = {
                "damage_detected": False,
                "raw_response": content,
                "confidence_score": 0.5,
                "summary": content[:500]
            }

        logger.info("OpenAI damage analysis completed", extra={"results": results})
        return results

    except Exception as e:
        logger.error(f"OpenAI API call failed: {str(e)}")
        raise


def store_damage_analysis(
    photo_id: str,
    project_id: str,
    results: Dict[str, Any]
) -> Dict[str, Any]:
    """
    Store damage analysis results in database.

    Args:
        photo_id: Photo ID
        project_id: Project ID
        results: Analysis results

    Returns:
        Created analysis record
    """
    query = """
        INSERT INTO ai_damage_analyses (
            photo_id, project_id, damage_detected, damage_types,
            severity, affected_areas, urgent_issues, confidence_score,
            summary, raw_results, created_at
        )
        VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, NOW())
        RETURNING id, photo_id, project_id, damage_detected, severity, confidence_score, created_at
    """

    params = (
        photo_id,
        project_id,
        results.get("damage_detected", False),
        json.dumps(results.get("damage_types", [])),
        results.get("severity"),
        json.dumps(results.get("affected_areas", [])),
        json.dumps(results.get("urgent_issues", [])),
        results.get("confidence_score", 0.0),
        results.get("summary"),
        json.dumps(results)
    )

    record = execute_insert_returning(query, params)

    # Update photo processing status
    execute_update(
        """
        UPDATE photos
        SET damage_analysis_completed = TRUE, updated_at = NOW()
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
    Send webhook notification for damage analysis completion.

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
    # ARN format: arn:aws:sqs:region:account-id:queue-name
    parts = arn.split(":")
    region = parts[3]
    account_id = parts[4]
    queue_name = parts[5]

    return f"https://sqs.{region}.amazonaws.com/{account_id}/{queue_name}"
