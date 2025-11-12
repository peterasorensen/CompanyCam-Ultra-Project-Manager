"""
AI Material Detector Lambda Function
Detects and counts materials using Replicate API.
"""
import json
import os
import sys
import time
from typing import Any, Dict, List, Optional

# Add shared directory to path
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "../../shared"))

from aws_clients import delete_sqs_message, send_sqs_message, get_secret
from db import execute_insert_returning, execute_update
from logger import get_logger

import replicate

logger = get_logger(__name__)

# Environment variables
WEBHOOK_QUEUE_URL = os.getenv("WEBHOOK_QUEUE_URL")
REPLICATE_API_KEY_SECRET = os.getenv("REPLICATE_API_KEY_SECRET", "companycam/replicate-api-key")

# Initialize Replicate client
replicate_api_key = None


def get_replicate_client():
    """Get initialized Replicate client."""
    global replicate_api_key

    if not replicate_api_key:
        secret = get_secret(REPLICATE_API_KEY_SECRET)
        replicate_api_key = secret.get("api_key")

        if not replicate_api_key:
            raise ValueError("Replicate API key not found in secrets")

        os.environ["REPLICATE_API_TOKEN"] = replicate_api_key

    return replicate


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Process SQS messages for material detection.

    Args:
        event: SQS event
        context: Lambda context

    Returns:
        Response with processing status
    """
    logger.info("Material detector started", extra={"event": event})

    get_replicate_client()

    processed_count = 0
    failed_count = 0

    try:
        for record in event.get("Records", []):
            try:
                process_material_detection(record)
                processed_count += 1

            except Exception as e:
                logger.error(
                    f"Failed to process material detection: {str(e)}",
                    extra={"record": record}
                )
                failed_count += 1

        logger.info(
            f"Material detection completed: {processed_count} succeeded, {failed_count} failed"
        )

        return {
            "statusCode": 200,
            "body": json.dumps({
                "processed": processed_count,
                "failed": failed_count
            })
        }

    except Exception as e:
        logger.error(f"Material detector failed: {str(e)}")
        raise


def process_material_detection(record: Dict[str, Any]) -> None:
    """
    Process individual material detection request.

    Args:
        record: SQS message record
    """
    message_body = json.loads(record["body"])
    receipt_handle = record["receiptHandle"]

    photo_id = message_body["photo_id"]
    project_id = message_body["project_id"]
    presigned_url = message_body["presigned_url"]

    logger.info(f"Detecting materials for photo {photo_id}")

    try:
        # Detect materials using Replicate
        material_results = detect_materials_with_replicate(presigned_url)

        # Store results in database
        detection_record = store_material_detection(
            photo_id=photo_id,
            project_id=project_id,
            results=material_results
        )

        logger.info(
            f"Stored material detection for photo {photo_id}",
            extra={"detection_id": detection_record["id"]}
        )

        # Send webhook notification
        if WEBHOOK_QUEUE_URL:
            send_webhook_notification(
                event_type="material_detection_completed",
                photo_id=photo_id,
                project_id=project_id,
                data=detection_record
            )

        # Delete message from queue
        queue_url = get_queue_url_from_arn(record["eventSourceARN"])
        delete_sqs_message(queue_url, receipt_handle)

    except Exception as e:
        logger.error(f"Material detection failed for photo {photo_id}: {str(e)}")
        raise


def detect_materials_with_replicate(image_url: str) -> Dict[str, Any]:
    """
    Detect and count materials using Replicate API.

    Args:
        image_url: URL of image to analyze

    Returns:
        Material detection results
    """
    logger.info("Calling Replicate API for material detection")

    try:
        # Use object detection model (e.g., YOLO or similar)
        # Note: Replace with actual construction material detection model
        output = replicate.run(
            "cjwbw/yolov8:ad2d25a13a8fa67aff4e2c99dadf5ae3c476ca8f02ec89e6b9f2d6e66f6e3d9a",
            input={
                "image": image_url,
                "conf": 0.25,  # Confidence threshold
                "iou": 0.45,   # IoU threshold
            }
        )

        # Process detection results
        materials_detected = []
        material_counts = {}

        # Parse output (format varies by model)
        if isinstance(output, list):
            for detection in output:
                material_type = classify_material_from_detection(detection)
                if material_type:
                    materials_detected.append({
                        "type": material_type,
                        "confidence": detection.get("confidence", 0.0),
                        "bbox": detection.get("bbox", []),
                    })

                    material_counts[material_type] = material_counts.get(material_type, 0) + 1

        results = {
            "materials_detected": materials_detected,
            "material_counts": material_counts,
            "total_objects": len(materials_detected),
            "model_used": "yolov8",
            "confidence_threshold": 0.25
        }

        logger.info(
            f"Material detection completed: {len(materials_detected)} objects",
            extra={"results": results}
        )

        return results

    except Exception as e:
        logger.error(f"Replicate API call failed: {str(e)}")
        raise


def classify_material_from_detection(detection: Dict[str, Any]) -> Optional[str]:
    """
    Classify material type from detection result.

    Args:
        detection: Detection result

    Returns:
        Material type or None
    """
    # Map detected objects to construction materials
    material_mapping = {
        # Roofing
        "roof": "roofing_shingles",
        "shingle": "roofing_shingles",
        "tile": "roofing_tiles",

        # Siding
        "siding": "siding",
        "brick": "brick",
        "stone": "stone",

        # Windows and doors
        "window": "windows",
        "door": "doors",

        # Structural
        "beam": "structural_beams",
        "column": "structural_columns",
        "wall": "walls",

        # Other materials
        "concrete": "concrete",
        "wood": "lumber",
        "metal": "metal",
        "glass": "glass",
    }

    detected_class = detection.get("class", "").lower()

    for key, material in material_mapping.items():
        if key in detected_class:
            return material

    # Return detected class if no mapping found
    return detected_class if detected_class else None


def store_material_detection(
    photo_id: str,
    project_id: str,
    results: Dict[str, Any]
) -> Dict[str, Any]:
    """
    Store material detection results in database.

    Args:
        photo_id: Photo ID
        project_id: Project ID
        results: Detection results

    Returns:
        Created detection record
    """
    query = """
        INSERT INTO ai_material_detections (
            photo_id, project_id, materials_detected, material_counts,
            total_objects, model_used, confidence_threshold,
            raw_results, created_at
        )
        VALUES (%s, %s, %s, %s, %s, %s, %s, %s, NOW())
        RETURNING id, photo_id, project_id, total_objects, material_counts, created_at
    """

    params = (
        photo_id,
        project_id,
        json.dumps(results.get("materials_detected", [])),
        json.dumps(results.get("material_counts", {})),
        results.get("total_objects", 0),
        results.get("model_used", "unknown"),
        results.get("confidence_threshold", 0.25),
        json.dumps(results)
    )

    record = execute_insert_returning(query, params)

    # Update photo processing status
    execute_update(
        """
        UPDATE photos
        SET material_detection_completed = TRUE, updated_at = NOW()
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
    Send webhook notification for material detection completion.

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
