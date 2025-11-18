# Database Migrations

This directory contains SQL migration scripts for the CompanyCam database.

## Migration Naming Convention

Migrations are named with the following pattern:
```
{number}_{description}.sql
{number}_{description}_rollback.sql
```

Example:
- `001_add_inference_fields_to_photos.sql` - Forward migration
- `001_add_inference_fields_to_photos_rollback.sql` - Rollback migration

## How to Run Migrations

### Using psql directly

```bash
# Run a migration
psql -h <host> -U <user> -d <database> -f 001_add_inference_fields_to_photos.sql

# Rollback a migration
psql -h <host> -U <user> -d <database> -f 001_add_inference_fields_to_photos_rollback.sql
```

### Using AWS RDS

```bash
# Connect to RDS instance
psql -h <rds-endpoint> -U postgres -d companycam

# Run migration
\i /path/to/migration/001_add_inference_fields_to_photos.sql
```

## Current Migrations

### 001 - Add Inference Fields to Photos
- **Created:** 2025-11-16
- **Description:** Adds ML inference support to the photos table
- **Changes:**
  - Adds `original_image_url` field
  - Adds `inference_image_url` field
  - Adds `inference_data` JSONB field
  - Adds `model_version` field
  - Creates indexes on `model_version` and `inference_data`

## Migration Best Practices

1. Always create both forward and rollback migrations
2. Test migrations on a dev/staging environment first
3. Use `IF NOT EXISTS` / `IF EXISTS` clauses to make migrations idempotent
4. Add comments to explain complex changes
5. Create indexes for fields that will be frequently queried
6. Use JSONB for flexible data structures that may evolve
