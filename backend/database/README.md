# CompanyCam Database Migration System

Production-ready database migration and management system for the CompanyCam Project Management backend.

## Overview

This directory contains a complete database migration system built for PostgreSQL RDS, including:

- **SQL Migrations**: Version-controlled schema migrations
- **Seed Data**: Industry templates, roles, permissions, and development data
- **Connection Management**: Production-ready connection pooling
- **Query Helpers**: Type-safe query builders and utilities
- **Migration Scripts**: Bash scripts for running migrations

## Directory Structure

```
database/
├── migrations/              # SQL migration files
│   ├── V001__initial_schema.sql
│   ├── V002__seed_industries.sql
│   ├── V003__seed_roles_permissions.sql
│   └── V004__seed_dev_data.sql
├── scripts/                 # Migration management scripts
│   ├── migrate.sh          # Run migrations
│   ├── rollback.sh         # Rollback migrations
│   └── seed.sh             # Seed database
├── utils/                   # Database utilities
│   ├── connection.ts       # Connection pool management
│   └── query-helpers.ts    # Query builders and helpers
├── package.json
└── README.md
```

## Prerequisites

- PostgreSQL 15.x or higher
- Node.js 18.x or higher
- Bash shell (for migration scripts)

## Environment Variables

Create a `.env` file in the project root with:

```env
# Database Configuration
DB_HOST=localhost
DB_PORT=5432
DB_NAME=companycam_db
DB_USER=postgres
DB_PASSWORD=your_password_here

# Optional
DB_POOL_MAX=20
DB_IDLE_TIMEOUT=30000
DB_CONNECTION_TIMEOUT=10000
DB_SSL=false
```

## Quick Start

### 1. Install Dependencies

```bash
cd backend/database
npm install
```

### 2. Run Migrations

```bash
# Run all pending migrations
npm run migrate

# Dry run to preview
npm run migrate:dry-run

# Run specific number of migrations
./scripts/migrate.sh --count 1
```

### 3. Seed Database

```bash
# Seed all data (industries, roles, dev data)
npm run seed

# Seed only industries
npm run seed:industries

# Seed only roles and permissions
npm run seed:roles

# Seed only development data
npm run seed:dev
```

### 4. Complete Setup

```bash
# Run migrations and seed in one command
npm run db:setup
```

## Migration Files

### V001 - Initial Schema
Creates the complete database schema:
- Domain types (email, phone)
- Enums (user_role, industry_type, etc.)
- 15+ tables (users, projects, photos, etc.)
- Indexes for performance
- Triggers and functions
- Views

### V002 - Industry Templates
Seeds 19 industry templates with default checklists:
- Roofing
- Restoration
- HVAC
- Solar
- Landscaping
- General Contracting
- Distribution
- Electrical
- Exteriors
- Fencing
- Flooring
- Painting
- Plumbing
- Pool Building
- Property Management
- Security
- Sign Installation
- Stone
- Windows & Doors

### V003 - Roles & Permissions
Sets up user roles and permission system:
- 4 user roles (admin, project_manager, field_technician, viewer)
- 8 permission types
- Automatic permission assignment via triggers
- Helper functions for permission checking

### V004 - Development Data
Seeds sample data for development/testing:
- 6 test users with different roles
- 9 sample projects across industries
- Checklists with completion tracking
- Photos with AI analysis data
- Audit log entries

**WARNING**: Only run V004 in development environments!

## Database Utilities

### Connection Management

```typescript
import { getDatabase, initializeDatabase } from './utils/connection';

// Initialize connection pool
await initializeDatabase();

// Get database instance
const db = getDatabase();

// Execute query
const result = await db.query('SELECT * FROM users WHERE id = $1', [userId]);

// Run transaction
await db.transaction(async (client) => {
  await client.query('INSERT INTO ...');
  await client.query('UPDATE ...');
});

// Health check
const health = await db.healthCheck();
console.log('Database health:', health);
```

### Query Helpers

```typescript
import { qb, insert, update, findOne, paginate } from './utils/query-helpers';

// Query builder
const result = await qb('users')
  .select('id', 'email', 'first_name', 'last_name')
  .where('role =', 'admin')
  .where('is_active =', true)
  .orderBy('created_at', 'DESC')
  .limit(10)
  .execute();

// Insert with returning
const user = await insert('users', {
  email: 'test@example.com',
  first_name: 'John',
  last_name: 'Doe',
  role: 'field_technician'
});

// Update with returning
const updated = await update(
  'users',
  { first_name: 'Jane' },
  'id = $1',
  [userId]
);

// Find one
const user = await findOne('users', 'email = $1', ['test@example.com']);

// Pagination
const result = await paginate(
  'SELECT * FROM projects WHERE status = $1',
  ['active'],
  { page: 1, limit: 20 }
);
```

## Migration Scripts

### migrate.sh

Run database migrations up or down.

```bash
# Run all pending migrations
./scripts/migrate.sh

# Run specific number of migrations
./scripts/migrate.sh --count 1

# Dry run
./scripts/migrate.sh --dry-run

# Rollback one migration
./scripts/migrate.sh --down --count 1
```

### rollback.sh

Convenience script for rolling back migrations.

```bash
# Rollback last migration
./scripts/rollback.sh

# Rollback last 3 migrations
./scripts/rollback.sh --count 3

# Rollback all migrations
./scripts/rollback.sh --all

# Dry run
./scripts/rollback.sh --dry-run
```

### seed.sh

Seed the database with data.

```bash
# Seed all data
./scripts/seed.sh

# Seed specific data
./scripts/seed.sh --industries
./scripts/seed.sh --roles
./scripts/seed.sh --dev-data

# Force reseed (clears existing data)
./scripts/seed.sh --force
```

## NPM Scripts

```bash
# Migrations
npm run migrate              # Run all pending migrations
npm run migrate:down         # Rollback one migration
npm run migrate:dry-run      # Preview migrations
npm run rollback             # Rollback last migration
npm run rollback:all         # Rollback all migrations

# Seeding
npm run seed                 # Seed all data
npm run seed:industries      # Seed industries only
npm run seed:roles           # Seed roles only
npm run seed:dev             # Seed dev data only

# Database Management
npm run db:setup             # Run migrations and seed
npm run db:reset             # Rollback all, then setup
npm run db:health            # Check database health
npm run test:connection      # Test database connection
```

## Development Workflow

### Initial Setup

```bash
# 1. Create database
createdb companycam_db

# 2. Run migrations
npm run migrate

# 3. Seed data
npm run seed
```

### Adding a New Migration

1. Create a new migration file: `migrations/V005__description.sql`
2. Write your SQL schema changes
3. Test locally: `npm run migrate:dry-run`
4. Run migration: `npm run migrate`

### Working with Dev Data

```bash
# Reset database to clean state with fresh data
npm run db:reset

# Or manually:
npm run rollback:all
npm run db:setup
```

## Test Users (V004 Dev Data)

After running `npm run seed:dev`, you'll have these test users:

| Email | Password | Role |
|-------|----------|------|
| admin@companycam.com | Password123! | Admin |
| pm@companycam.com | Password123! | Project Manager |
| tech@companycam.com | Password123! | Field Technician |
| viewer@companycam.com | Password123! | Viewer |

## Production Deployment

### RDS Setup

1. Create PostgreSQL RDS instance
2. Configure security groups
3. Set environment variables
4. Run migrations:

```bash
# Production migration
export NODE_ENV=production
npm run migrate
npm run seed:industries
npm run seed:roles
```

**DO NOT** run `seed:dev` in production!

### Migration Strategy

1. **Backup database** before migrations
2. Run migrations during maintenance window
3. Test rollback procedure
4. Monitor application logs
5. Keep migration history in version control

## Troubleshooting

### Connection Issues

```bash
# Test connection
npm run test:connection

# Check health
npm run db:health
```

### Migration Failures

1. Check error logs in terminal
2. Verify SQL syntax in migration file
3. Check for constraint violations
4. Rollback if needed: `npm run rollback`

### Permission Errors

Ensure database user has proper permissions:

```sql
GRANT ALL PRIVILEGES ON DATABASE companycam_db TO your_user;
GRANT ALL ON ALL TABLES IN SCHEMA public TO your_user;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO your_user;
```

## Database Schema

### Key Tables

- **users**: User accounts and authentication
- **projects**: Project data with location and status
- **photos**: Photo metadata with AI analysis
- **checklists**: Project checklists from templates
- **industry_templates**: Template checklists per industry
- **audit_log**: Audit trail of all changes

### Relationships

```
users
  ↓
projects
  ↓
photos, checklists
  ↓
checklist_items
  ↓
checklist_item_photos
```

## Performance

- Connection pooling (default: 20 connections)
- Indexed foreign keys
- Full-text search indexes
- Composite indexes for common queries
- JSONB indexes for AI analysis data
- Soft delete support

## Security

- Parameterized queries (SQL injection prevention)
- Transaction support with automatic rollback
- Connection pooling with timeouts
- SSL support for RDS connections
- Audit logging for all mutations

## License

Proprietary - CompanyCam Project Management System

## Support

For issues or questions, contact the backend team.
