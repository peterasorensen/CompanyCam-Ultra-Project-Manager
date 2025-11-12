# Quick Start Guide

Get your CompanyCam database up and running in minutes.

## Prerequisites

- PostgreSQL 15.x installed and running
- Node.js 18.x or higher
- Basic knowledge of SQL and terminal commands

## 5-Minute Setup

### 1. Create Database

```bash
# Using psql
psql -U postgres
CREATE DATABASE companycam_db;
\q

# Or using createdb
createdb companycam_db
```

### 2. Configure Environment

```bash
cd backend/database
cp .env.example .env

# Edit .env with your database credentials
nano .env
```

Update these values in `.env`:
```env
DB_HOST=localhost
DB_PORT=5432
DB_NAME=companycam_db
DB_USER=postgres
DB_PASSWORD=your_password
```

### 3. Install Dependencies

```bash
npm install
```

### 4. Run Migrations

```bash
npm run migrate
```

This will create:
- All database tables (15+ tables)
- Indexes for performance
- Functions and triggers
- Views

### 5. Seed Data

```bash
# Seed industry templates and roles
npm run seed:industries
npm run seed:roles

# Optional: Add development test data
npm run seed:dev
```

### 6. Verify Setup

```bash
# Test connection
npm run test:connection

# Check health
npm run db:health
```

You're done! Database is ready.

## What Got Created?

### Tables (15+)
- `users` - User accounts
- `projects` - Project data
- `photos` - Photo metadata with AI analysis
- `checklists` - Project checklists
- `checklist_items` - Checklist tasks
- `industry_templates` - 19 industry templates
- `reports` - Generated reports
- `audit_log` - Audit trail
- And more...

### Sample Data (if you ran seed:dev)
- 6 test users
- 9 sample projects
- Checklists with items
- Photos with AI data

## Test Users

After running `npm run seed:dev`:

```
Admin:     admin@companycam.com / Password123!
PM:        pm@companycam.com / Password123!
Tech:      tech@companycam.com / Password123!
Viewer:    viewer@companycam.com / Password123!
```

## Common Commands

```bash
# Run migrations
npm run migrate

# Rollback last migration
npm run rollback

# Reset database (⚠️ deletes all data)
npm run db:reset

# Seed specific data
npm run seed:industries      # Just industries
npm run seed:roles          # Just roles
npm run seed:dev            # Development data

# Health checks
npm run db:health           # Database health
npm run test:connection     # Connection test
```

## Using in Your Code

### Basic Query

```typescript
import { getDatabase } from './database/utils';

// Initialize connection
await getDatabase().connect();

// Query
const result = await getDatabase().query(
  'SELECT * FROM users WHERE email = $1',
  ['test@example.com']
);
```

### Using Query Builder

```typescript
import { qb } from './database/utils';

const users = await qb('users')
  .select('id', 'email', 'first_name')
  .where('role =', 'admin')
  .where('is_active =', true)
  .orderBy('created_at', 'DESC')
  .limit(10)
  .execute();
```

### Using Helpers

```typescript
import { insert, findOne, update } from './database/utils';

// Insert
const user = await insert('users', {
  email: 'new@example.com',
  first_name: 'John',
  last_name: 'Doe',
  role: 'field_technician'
});

// Find
const found = await findOne('users', 'id = $1', [user.id]);

// Update
const updated = await update(
  'users',
  { first_name: 'Jane' },
  'id = $1',
  [user.id]
);
```

### Transactions

```typescript
import { withTransaction } from './database/utils';

await withTransaction(async (client) => {
  // All queries use same client
  await client.query('INSERT INTO projects ...');
  await client.query('INSERT INTO checklists ...');
  // Auto-commits on success, auto-rolls back on error
});
```

## Troubleshooting

### Can't Connect

```bash
# Check PostgreSQL is running
pg_isready

# Test connection manually
psql -U postgres -d companycam_db

# Check environment variables
cat .env
```

### Migration Failed

```bash
# View migration file
cat migrations/V001__initial_schema.sql

# Rollback
npm run rollback

# Fix issue, then retry
npm run migrate
```

### Permission Denied

```sql
-- Grant permissions (run in psql as superuser)
GRANT ALL PRIVILEGES ON DATABASE companycam_db TO your_user;
GRANT ALL ON ALL TABLES IN SCHEMA public TO your_user;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO your_user;
```

## Next Steps

1. **Read the README** - Full documentation in `README.md`
2. **Explore migrations** - See `migrations/` directory
3. **Check utilities** - Look at `utils/` for helpers
4. **Build your API** - Use the database in your backend

## Production Deployment

For RDS/Production setup:

```bash
# Set production environment
export NODE_ENV=production

# Update .env with RDS credentials
DB_HOST=your-rds-endpoint.rds.amazonaws.com
DB_SSL=true

# Run migrations only (no dev data)
npm run migrate
npm run seed:industries
npm run seed:roles
```

**Never run `seed:dev` in production!**

## Need Help?

- Check `README.md` for detailed docs
- View migration files for schema details
- Check scripts in `scripts/` directory
- Contact backend team for support

---

Happy coding! 🚀
