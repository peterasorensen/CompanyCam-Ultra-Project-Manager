"""
Photo Processor Lambda Function
Triggered by S3 upload, orchestrates AI processing pipeline.
"""
import json
import os
import sys
from typing import Any, Dict, List
from urllib.parse import unquote_plus

# Add shared directory to path
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "../../shared"))

from aws_clients import AWSClients, send_sqs_message, get_s3_presigned_url
from db import execute_insert_returning, execute_update
from logger import get_logger

logger = get_logger(__name__)

# Environment variables
DAMAGE_ANALYZER_QUEUE_URL = os.getenv("DAMAGE_ANALYZER_QUEUE_URL")
MATERIAL_DETECTOR_QUEUE_URL = os.getenv("MATERIAL_DETECTOR_QUEUE_URL")
VOLUME_ESTIMATOR_QUEUE_URL = os.getenv("VOLUME_ESTIMATOR_QUEUE_URL")


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Process S3 photo upload events and dispatch to AI workers.

    Args:
        event: S3 event notification
        context: Lambda context

    Returns:
        Response with processing status
    """
    logger.info("Photo processor started", extra={"event": event})

    try:
        processed_photos = []

        for record in event.get("Records", []):
            try:
                photo_result = process_photo_upload(record)
                processed_photos.append(photo_result)

            except Exception as e:
                logger.error(
                    f"Failed to process photo: {str(e)}",
                    extra={"record": record}
                )
                # Continue processing other photos
                continue

        logger.info(
            f"Processed {len(processed_photos)} photos successfully",
            extra={"processed_count": len(processed_photos)}
        )

        return {
            "statusCode": 200,
            "body": json.dumps({
                "message": f"Processed {len(processed_photos)} photos",
                "photos": processed_photos
            })
        }

    except Exception as e:
        logger.error(f"Photo processor failed: {str(e)}")
        raise


def process_photo_upload(record: Dict[str, Any]) -> Dict[str, Any]:
    """
    Process individual S3 upload record.

    Args:
        record: S3 event record

    Returns:
        Processing result
    """
    # Extract S3 event details
    bucket = record["s3"]["bucket"]["name"]
    key = unquote_plus(record["s3"]["object"]["key"])
    size = record["s3"]["object"]["size"]
    etag = record["s3"]["object"].get("eTag")

    logger.info(f"Processing photo: s3://{bucket}/{key}")

    # Parse key to extract metadata (e.g., projects/{project_id}/photos/{photo_id}.jpg)
    key_parts = key.split("/")
    if len(key_parts) >= 4 and key_parts[0] == "projects" and key_parts[2] == "photos":
        project_id = key_parts[1]
        photo_filename = key_parts[3]
        photo_id = photo_filename.rsplit(".", 1)[0]
    else:
        logger.warning(f"Unexpected key format: {key}")
        project_id = "unknown"
        photo_id = key.rsplit("/", 1)[-1].rsplit(".", 1)[0]

    # Create or update photo record in database
    photo_record = create_photo_record(
        photo_id=photo_id,
        project_id=project_id,
        s3_bucket=bucket,
        s3_key=key,
        file_size=size,
        etag=etag
    )

    logger.info(f"Created photo record: {photo_record['id']}")

    # Generate presigned URL for AI workers
    presigned_url = get_s3_presigned_url(bucket, key, expiration=3600)

    # Dispatch to AI processing queues
    dispatched_jobs = dispatch_to_ai_workers(
        photo_id=photo_record["id"],
        project_id=project_id,
        s3_uri=f"s3://{bucket}/{key}",
        presigned_url=presigned_url
    )

    logger.info(
        f"Dispatched {len(dispatched_jobs)} AI jobs for photo {photo_record['id']}",
        extra={"jobs": dispatched_jobs}
    )

    # Update photo status
    execute_update(
        """
        UPDATE photos
        SET processing_status = %s, updated_at = NOW()
        WHERE id = %s
        """,
        ("processing", photo_record["id"])
    )

    return {
        "photo_id": photo_record["id"],
        "project_id": project_id,
        "s3_uri": f"s3://{bucket}/{key}",
        "dispatched_jobs": dispatched_jobs
    }


def create_photo_record(
    photo_id: str,
    project_id: str,
    s3_bucket: str,
    s3_key: str,
    file_size: int,
    etag: str
) -> Dict[str, Any]:
    """
    Create photo record in database.

    Args:
        photo_id: Photo ID
        project_id: Project ID
        s3_bucket: S3 bucket name
        s3_key: S3 object key
        file_size: File size in bytes
        etag: S3 ETag

    Returns:
        Created photo record
    """
    query = """
        INSERT INTO photos (
            id, project_id, s3_bucket, s3_key, file_size, etag,
            processing_status, created_at, updated_at
        )
        VALUES (%s, %s, %s, %s, %s, %s, %s, NOW(), NOW())
        ON CONFLICT (id)
        DO UPDATE SET
            s3_bucket = EXCLUDED.s3_bucket,
            s3_key = EXCLUDED.s3_key,
            file_size = EXCLUDED.file_size,
            etag = EXCLUDED.etag,
            processing_status = %s,
            updated_at = NOW()
        RETURNING id, project_id, s3_bucket, s3_key, processing_status, created_at
    """

    params = (
        photo_id, project_id, s3_bucket, s3_key, file_size, etag,
        "uploaded", "uploaded"
    )

    return execute_insert_returning(query, params)


def dispatch_to_ai_workers(
    photo_id: str,
    project_id: str,
    s3_uri: str,
    presigned_url: str
) -> List[str]:
    """
    Dispatch photo to AI worker queues.

    Args:
        photo_id: Photo ID
        project_id: Project ID
        s3_uri: S3 URI of photo
        presigned_url: Presigned URL for photo access

    Returns:
        List of dispatched job types
    """
    dispatched = []

    base_message = {
        "photo_id": photo_id,
        "project_id": project_id,
        "s3_uri": s3_uri,
        "presigned_url": presigned_url
    }

    # Dispatch to damage analyzer
    if DAMAGE_ANALYZER_QUEUE_URL:
        try:
            send_sqs_message(DAMAGE_ANALYZER_QUEUE_URL, base_message)
            dispatched.append("damage_analysis")
        except Exception as e:
            logger.error(f"Failed to dispatch to damage analyzer: {str(e)}")

    # Dispatch to material detector
    if MATERIAL_DETECTOR_QUEUE_URL:
        try:
            send_sqs_message(MATERIAL_DETECTOR_QUEUE_URL, base_message)
            dispatched.append("material_detection")
        except Exception as e:
            logger.error(f"Failed to dispatch to material detector: {str(e)}")

    # Dispatch to volume estimator
    if VOLUME_ESTIMATOR_QUEUE_URL:
        try:
            send_sqs_message(VOLUME_ESTIMATOR_QUEUE_URL, base_message)
            dispatched.append("volume_estimation")
        except Exception as e:
            logger.error(f"Failed to dispatch to volume estimator: {str(e)}")

    return dispatched
