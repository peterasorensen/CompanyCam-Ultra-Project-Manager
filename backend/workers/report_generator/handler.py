"""
Report Generator Lambda Function
Generates PDF reports from project data and analysis results.
"""
import io
import json
import os
import sys
from datetime import datetime
from typing import Any, Dict, List, Optional

# Add shared directory to path
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "../../shared"))

from aws_clients import (
    delete_sqs_message,
    send_sqs_message,
    upload_to_s3,
    get_s3_presigned_url,
    download_from_s3,
)
from db import execute_query, execute_insert_returning, execute_update
from logger import get_logger

from reportlab.lib import colors
from reportlab.lib.pagesizes import letter, A4
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import inch
from reportlab.platypus import (
    SimpleDocTemplate,
    Paragraph,
    Spacer,
    Table,
    TableStyle,
    PageBreak,
    Image,
)
from reportlab.lib.enums import TA_LEFT, TA_CENTER, TA_RIGHT

logger = get_logger(__name__)

# Environment variables
WEBHOOK_QUEUE_URL = os.getenv("WEBHOOK_QUEUE_URL")
REPORTS_S3_BUCKET = os.getenv("REPORTS_S3_BUCKET", "companycam-reports")


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Process SQS messages for report generation.

    Args:
        event: SQS event
        context: Lambda context

    Returns:
        Response with processing status
    """
    logger.info("Report generator started", extra={"event": event})

    processed_count = 0
    failed_count = 0

    try:
        for record in event.get("Records", []):
            try:
                process_report_generation(record)
                processed_count += 1

            except Exception as e:
                logger.error(
                    f"Failed to process report generation: {str(e)}",
                    extra={"record": record}
                )
                failed_count += 1

        logger.info(
            f"Report generation completed: {processed_count} succeeded, {failed_count} failed"
        )

        return {
            "statusCode": 200,
            "body": json.dumps({
                "processed": processed_count,
                "failed": failed_count
            })
        }

    except Exception as e:
        logger.error(f"Report generator failed: {str(e)}")
        raise


def process_report_generation(record: Dict[str, Any]) -> None:
    """
    Process individual report generation request.

    Args:
        record: SQS message record
    """
    message_body = json.loads(record["body"])
    receipt_handle = record["receiptHandle"]

    report_id = message_body.get("report_id")
    project_id = message_body["project_id"]
    report_type = message_body.get("report_type", "project_summary")
    requested_by = message_body.get("requested_by")

    logger.info(f"Generating {report_type} report for project {project_id}")

    try:
        # Gather project data
        project_data = gather_project_data(project_id)

        # Generate PDF report
        pdf_buffer = generate_pdf_report(
            project_id=project_id,
            report_type=report_type,
            project_data=project_data
        )

        # Upload to S3
        report_filename = f"reports/{project_id}/{report_type}_{datetime.utcnow().strftime('%Y%m%d_%H%M%S')}.pdf"
        s3_uri = upload_to_s3(
            bucket=REPORTS_S3_BUCKET,
            key=report_filename,
            data=pdf_buffer.getvalue(),
            content_type="application/pdf",
            metadata={
                "project_id": project_id,
                "report_type": report_type,
                "generated_at": datetime.utcnow().isoformat()
            }
        )

        # Generate presigned URL
        presigned_url = get_s3_presigned_url(
            bucket=REPORTS_S3_BUCKET,
            key=report_filename,
            expiration=86400  # 24 hours
        )

        # Store report record in database
        report_record = store_report_record(
            report_id=report_id,
            project_id=project_id,
            report_type=report_type,
            s3_uri=s3_uri,
            requested_by=requested_by
        )

        logger.info(
            f"Generated report {report_record['id']} for project {project_id}",
            extra={"report_id": report_record["id"], "s3_uri": s3_uri}
        )

        # Send webhook notification
        if WEBHOOK_QUEUE_URL:
            send_webhook_notification(
                event_type="report_generated",
                project_id=project_id,
                data={
                    "report_id": report_record["id"],
                    "report_type": report_type,
                    "download_url": presigned_url
                }
            )

        # Delete message from queue
        queue_url = get_queue_url_from_arn(record["eventSourceARN"])
        delete_sqs_message(queue_url, receipt_handle)

    except Exception as e:
        logger.error(f"Report generation failed for project {project_id}: {str(e)}")
        raise


def gather_project_data(project_id: str) -> Dict[str, Any]:
    """
    Gather all data needed for report generation.

    Args:
        project_id: Project ID

    Returns:
        Project data dictionary
    """
    logger.info(f"Gathering data for project {project_id}")

    # Get project details
    project = execute_query(
        """
        SELECT p.*, u.email as owner_email, u.full_name as owner_name
        FROM projects p
        LEFT JOIN users u ON p.owner_id = u.id
        WHERE p.id = %s
        """,
        (project_id,),
        fetch_one=True
    )

    if not project:
        raise ValueError(f"Project {project_id} not found")

    # Get photos
    photos = execute_query(
        """
        SELECT id, s3_key, file_size, created_at,
               damage_analysis_completed, material_detection_completed,
               volume_estimation_completed
        FROM photos
        WHERE project_id = %s
        ORDER BY created_at DESC
        """,
        (project_id,)
    )

    # Get damage analyses
    damage_analyses = execute_query(
        """
        SELECT photo_id, damage_detected, damage_types, severity,
               affected_areas, urgent_issues, confidence_score, summary
        FROM ai_damage_analyses
        WHERE project_id = %s
        ORDER BY created_at DESC
        """,
        (project_id,)
    )

    # Get material detections
    material_detections = execute_query(
        """
        SELECT photo_id, material_counts, total_objects
        FROM ai_material_detections
        WHERE project_id = %s
        ORDER BY created_at DESC
        """,
        (project_id,)
    )

    # Get volume estimations
    volume_estimations = execute_query(
        """
        SELECT photo_id, total_area_sqft, total_volume_cuft,
               total_volume_cuyd, confidence_score
        FROM ai_volume_estimations
        WHERE project_id = %s
        ORDER BY created_at DESC
        """,
        (project_id,)
    )

    return {
        "project": project,
        "photos": photos or [],
        "damage_analyses": damage_analyses or [],
        "material_detections": material_detections or [],
        "volume_estimations": volume_estimations or [],
    }


def generate_pdf_report(
    project_id: str,
    report_type: str,
    project_data: Dict[str, Any]
) -> io.BytesIO:
    """
    Generate PDF report from project data.

    Args:
        project_id: Project ID
        report_type: Type of report
        project_data: Project data

    Returns:
        PDF as BytesIO buffer
    """
    logger.info(f"Generating PDF for {report_type}")

    buffer = io.BytesIO()
    doc = SimpleDocTemplate(buffer, pagesize=letter)
    story = []
    styles = getSampleStyleSheet()

    # Custom styles
    title_style = ParagraphStyle(
        "CustomTitle",
        parent=styles["Heading1"],
        fontSize=24,
        textColor=colors.HexColor("#1a237e"),
        spaceAfter=30,
        alignment=TA_CENTER
    )

    heading_style = ParagraphStyle(
        "CustomHeading",
        parent=styles["Heading2"],
        fontSize=16,
        textColor=colors.HexColor("#283593"),
        spaceAfter=12,
        spaceBefore=12
    )

    # Title
    project = project_data["project"]
    story.append(Paragraph(f"CompanyCam Project Report", title_style))
    story.append(Paragraph(f"{project['name']}", styles["Heading2"]))
    story.append(Spacer(1, 0.2 * inch))

    # Project Information
    story.append(Paragraph("Project Information", heading_style))

    project_info = [
        ["Project ID:", project["id"]],
        ["Address:", project.get("address", "N/A")],
        ["Owner:", project.get("owner_name", "N/A")],
        ["Status:", project.get("status", "N/A")],
        ["Created:", project["created_at"].strftime("%Y-%m-%d") if project.get("created_at") else "N/A"],
    ]

    project_table = Table(project_info, colWidths=[2 * inch, 4 * inch])
    project_table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (0, -1), colors.HexColor("#f5f5f5")),
        ("TEXTCOLOR", (0, 0), (-1, -1), colors.black),
        ("ALIGN", (0, 0), (-1, -1), "LEFT"),
        ("FONTNAME", (0, 0), (0, -1), "Helvetica-Bold"),
        ("FONTSIZE", (0, 0), (-1, -1), 10),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 8),
        ("GRID", (0, 0), (-1, -1), 0.5, colors.grey),
    ]))

    story.append(project_table)
    story.append(Spacer(1, 0.3 * inch))

    # Photos Summary
    photos = project_data["photos"]
    story.append(Paragraph("Photos Summary", heading_style))
    story.append(Paragraph(f"Total photos: {len(photos)}", styles["Normal"]))
    story.append(Spacer(1, 0.2 * inch))

    # Damage Analysis Summary
    damage_analyses = project_data["damage_analyses"]
    if damage_analyses:
        story.append(Paragraph("Damage Analysis", heading_style))

        damage_with_issues = [d for d in damage_analyses if d.get("damage_detected")]
        story.append(Paragraph(
            f"Photos analyzed: {len(damage_analyses)} | Damage detected: {len(damage_with_issues)}",
            styles["Normal"]
        ))

        if damage_with_issues:
            damage_data = [["Photo", "Severity", "Types", "Summary"]]

            for analysis in damage_with_issues[:5]:  # Show top 5
                photo_id = str(analysis["photo_id"])[:8]
                severity = analysis.get("severity", "N/A")
                types = ", ".join(json.loads(analysis.get("damage_types", "[]"))[:3])
                summary = (analysis.get("summary") or "")[:100]

                damage_data.append([photo_id, severity, types, summary])

            damage_table = Table(damage_data, colWidths=[1 * inch, 1 * inch, 2 * inch, 2.5 * inch])
            damage_table.setStyle(TableStyle([
                ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#1a237e")),
                ("TEXTCOLOR", (0, 0), (-1, 0), colors.whitesmoke),
                ("ALIGN", (0, 0), (-1, -1), "LEFT"),
                ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
                ("FONTSIZE", (0, 0), (-1, 0), 10),
                ("BOTTOMPADDING", (0, 0), (-1, 0), 12),
                ("BACKGROUND", (0, 1), (-1, -1), colors.beige),
                ("GRID", (0, 0), (-1, -1), 0.5, colors.grey),
            ]))

            story.append(damage_table)

        story.append(Spacer(1, 0.3 * inch))

    # Material Detection Summary
    material_detections = project_data["material_detections"]
    if material_detections:
        story.append(Paragraph("Material Detection", heading_style))

        # Aggregate material counts
        total_materials = {}
        for detection in material_detections:
            counts = json.loads(detection.get("material_counts", "{}"))
            for material, count in counts.items():
                total_materials[material] = total_materials.get(material, 0) + count

        if total_materials:
            material_data = [["Material", "Count"]]
            for material, count in sorted(total_materials.items(), key=lambda x: x[1], reverse=True)[:10]:
                material_data.append([material.replace("_", " ").title(), str(count)])

            material_table = Table(material_data, colWidths=[4 * inch, 2 * inch])
            material_table.setStyle(TableStyle([
                ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#1a237e")),
                ("TEXTCOLOR", (0, 0), (-1, 0), colors.whitesmoke),
                ("ALIGN", (0, 0), (-1, -1), "LEFT"),
                ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
                ("FONTSIZE", (0, 0), (-1, 0), 10),
                ("GRID", (0, 0), (-1, -1), 0.5, colors.grey),
            ]))

            story.append(material_table)

        story.append(Spacer(1, 0.3 * inch))

    # Volume Estimation Summary
    volume_estimations = project_data["volume_estimations"]
    if volume_estimations:
        story.append(Paragraph("Volume Estimations", heading_style))

        total_area = sum(v.get("total_area_sqft", 0) for v in volume_estimations)
        total_volume = sum(v.get("total_volume_cuyd", 0) for v in volume_estimations)

        story.append(Paragraph(f"Total estimated area: {total_area:,.2f} sq ft", styles["Normal"]))
        story.append(Paragraph(f"Total estimated volume: {total_volume:,.2f} cu yd", styles["Normal"]))
        story.append(Spacer(1, 0.2 * inch))

    # Footer
    story.append(Spacer(1, 0.5 * inch))
    story.append(Paragraph(
        f"Report generated: {datetime.utcnow().strftime('%Y-%m-%d %H:%M:%S')} UTC",
        ParagraphStyle("Footer", parent=styles["Normal"], fontSize=8, textColor=colors.grey)
    ))
    story.append(Paragraph(
        "CompanyCam - AI-Powered Project Management",
        ParagraphStyle("Footer", parent=styles["Normal"], fontSize=8, textColor=colors.grey)
    ))

    # Build PDF
    doc.build(story)
    buffer.seek(0)

    logger.info("PDF generated successfully")
    return buffer


def store_report_record(
    report_id: Optional[str],
    project_id: str,
    report_type: str,
    s3_uri: str,
    requested_by: Optional[str]
) -> Dict[str, Any]:
    """
    Store report record in database.

    Args:
        report_id: Report ID (optional)
        project_id: Project ID
        report_type: Report type
        s3_uri: S3 URI of generated report
        requested_by: User who requested the report

    Returns:
        Created report record
    """
    query = """
        INSERT INTO reports (
            id, project_id, report_type, s3_uri, status,
            requested_by, created_at
        )
        VALUES (COALESCE(%s, gen_random_uuid()), %s, %s, %s, %s, %s, NOW())
        RETURNING id, project_id, report_type, s3_uri, status, created_at
    """

    params = (report_id, project_id, report_type, s3_uri, "completed", requested_by)

    return execute_insert_returning(query, params)


def send_webhook_notification(
    event_type: str,
    project_id: str,
    data: Dict[str, Any]
) -> None:
    """
    Send webhook notification for report generation.

    Args:
        event_type: Event type
        project_id: Project ID
        data: Event data
    """
    try:
        message = {
            "event_type": event_type,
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
