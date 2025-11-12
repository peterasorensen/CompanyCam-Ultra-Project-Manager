-- ============================================================================
-- CompanyCam Project Management - PostgreSQL Database Schema
-- Version: 1.0
-- Database: PostgreSQL 15.x
-- ============================================================================

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";  -- For text search
CREATE EXTENSION IF NOT EXISTS "postgis";   -- For geospatial data (optional)

-- ============================================================================
-- DOMAIN TYPES
-- ============================================================================

CREATE DOMAIN email AS VARCHAR(255)
    CHECK (VALUE ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');

CREATE DOMAIN phone AS VARCHAR(20)
    CHECK (VALUE ~ '^\+?[0-9]{10,15}$');

-- ============================================================================
-- ENUMS
-- ============================================================================

CREATE TYPE user_role AS ENUM (
    'admin',
    'project_manager',
    'field_technician',
    'viewer'
);

CREATE TYPE permission_type AS ENUM (
    'create_project',
    'delete_project',
    'upload_photo',
    'delete_photo',
    'create_checklist',
    'complete_checklist',
    'generate_report',
    'manage_users'
);

CREATE TYPE project_status AS ENUM (
    'active',
    'completed',
    'archived',
    'on_hold'
);

CREATE TYPE industry_type AS ENUM (
    'roofing',
    'restoration',
    'hvac',
    'solar',
    'landscaping',
    'general_contracting',
    'distribution',
    'electrical',
    'exteriors',
    'fencing',
    'flooring',
    'painting',
    'plumbing',
    'pool_building',
    'property_management',
    'security',
    'sign_installation',
    'stone',
    'windows_doors'
);

CREATE TYPE analysis_status AS ENUM (
    'pending',
    'processing',
    'completed',
    'failed'
);

CREATE TYPE damage_type AS ENUM (
    'hail_impact',
    'wind_damage',
    'missing_shingles',
    'water_damage',
    'structural_damage',
    'cracking',
    'deterioration'
);

CREATE TYPE damage_severity AS ENUM (
    'minor',
    'moderate',
    'severe',
    'critical'
);

CREATE TYPE material_type AS ENUM (
    'shingles',
    'plywood',
    'gravel',
    'mulch',
    'lumber',
    'concrete',
    'bricks',
    'tiles',
    'other'
);

CREATE TYPE report_type AS ENUM (
    'insurance_claim',
    'project_progress',
    'material_delivery',
    'inspection',
    'custom'
);

CREATE TYPE report_status AS ENUM (
    'generating',
    'completed',
    'failed'
);

-- ============================================================================
-- TABLES
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Users Table
-- ----------------------------------------------------------------------------
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email email NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    phone phone,
    company_name VARCHAR(255),
    role user_role NOT NULL DEFAULT 'field_technician',
    is_active BOOLEAN NOT NULL DEFAULT true,
    email_verified BOOLEAN NOT NULL DEFAULT false,
    last_login_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_role ON users(role);
CREATE INDEX idx_users_company ON users(company_name);

-- ----------------------------------------------------------------------------
-- User Permissions Table (Many-to-Many)
-- ----------------------------------------------------------------------------
CREATE TABLE user_permissions (
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    permission permission_type NOT NULL,
    granted_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    granted_by UUID REFERENCES users(id) ON DELETE SET NULL,
    PRIMARY KEY (user_id, permission)
);

CREATE INDEX idx_user_permissions_user ON user_permissions(user_id);

-- ----------------------------------------------------------------------------
-- Refresh Tokens Table
-- ----------------------------------------------------------------------------
CREATE TABLE refresh_tokens (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token_hash VARCHAR(255) NOT NULL UNIQUE,
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    revoked_at TIMESTAMP WITH TIME ZONE,
    is_revoked BOOLEAN NOT NULL DEFAULT false
);

CREATE INDEX idx_refresh_tokens_user ON refresh_tokens(user_id);
CREATE INDEX idx_refresh_tokens_hash ON refresh_tokens(token_hash);
CREATE INDEX idx_refresh_tokens_expires ON refresh_tokens(expires_at);

-- ----------------------------------------------------------------------------
-- Projects Table
-- ----------------------------------------------------------------------------
CREATE TABLE projects (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255) NOT NULL,
    description TEXT,
    industry industry_type NOT NULL,
    status project_status NOT NULL DEFAULT 'active',

    -- Address information
    street_address VARCHAR(255),
    city VARCHAR(100),
    state VARCHAR(50),
    zip_code VARCHAR(20),
    country VARCHAR(50) DEFAULT 'USA',
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),

    -- Metadata
    created_by UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    photo_count INTEGER NOT NULL DEFAULT 0,
    checklist_count INTEGER NOT NULL DEFAULT 0,
    completion_percentage DECIMAL(5, 2) NOT NULL DEFAULT 0.00,

    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,

    -- Soft delete
    deleted_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_projects_status ON projects(status) WHERE deleted_at IS NULL;
CREATE INDEX idx_projects_industry ON projects(industry) WHERE deleted_at IS NULL;
CREATE INDEX idx_projects_created_by ON projects(created_by);
CREATE INDEX idx_projects_location ON projects USING GIST (
    ll_to_earth(latitude::float8, longitude::float8)
) WHERE latitude IS NOT NULL AND longitude IS NOT NULL;
CREATE INDEX idx_projects_created_at ON projects(created_at DESC);

-- Full-text search index
CREATE INDEX idx_projects_search ON projects USING gin(
    to_tsvector('english', name || ' ' || COALESCE(description, '') || ' ' || COALESCE(city, ''))
);

-- ----------------------------------------------------------------------------
-- Photos Table
-- ----------------------------------------------------------------------------
CREATE TABLE photos (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES projects(id) ON DELETE CASCADE,

    -- File information
    file_name VARCHAR(255) NOT NULL,
    file_size BIGINT NOT NULL,
    mime_type VARCHAR(50) NOT NULL,
    s3_key VARCHAR(500) NOT NULL UNIQUE,
    s3_bucket VARCHAR(100) NOT NULL,
    url TEXT NOT NULL,
    thumbnail_url TEXT NOT NULL,

    -- Image dimensions
    width INTEGER NOT NULL,
    height INTEGER NOT NULL,

    -- Timestamps
    captured_at TIMESTAMP WITH TIME ZONE,
    uploaded_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    uploaded_by UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,

    -- Metadata (JSONB for flexible schema)
    metadata JSONB,

    -- AI Analysis results (JSONB for flexible schema)
    ai_analysis JSONB,
    analysis_status analysis_status NOT NULL DEFAULT 'pending',
    analyzed_at TIMESTAMP WITH TIME ZONE,

    -- Soft delete
    deleted_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_photos_project ON photos(project_id) WHERE deleted_at IS NULL;
CREATE INDEX idx_photos_uploaded_by ON photos(uploaded_by);
CREATE INDEX idx_photos_analysis_status ON photos(analysis_status) WHERE deleted_at IS NULL;
CREATE INDEX idx_photos_uploaded_at ON photos(uploaded_at DESC);
CREATE INDEX idx_photos_captured_at ON photos(captured_at DESC);

-- JSONB indexes for AI analysis queries
CREATE INDEX idx_photos_ai_analysis ON photos USING gin(ai_analysis);
CREATE INDEX idx_photos_metadata ON photos USING gin(metadata);

-- Specific JSONB path indexes for common queries
CREATE INDEX idx_photos_damage_type ON photos USING gin(
    (ai_analysis->'damage_detection'->'damage_types')
) WHERE ai_analysis IS NOT NULL;

CREATE INDEX idx_photos_materials ON photos USING gin(
    (ai_analysis->'material_detection'->'materials')
) WHERE ai_analysis IS NOT NULL;

-- ----------------------------------------------------------------------------
-- Videos Table
-- ----------------------------------------------------------------------------
CREATE TABLE videos (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES projects(id) ON DELETE CASCADE,

    -- File information
    file_name VARCHAR(255) NOT NULL,
    file_size BIGINT NOT NULL,
    mime_type VARCHAR(50) NOT NULL,
    s3_key VARCHAR(500) NOT NULL UNIQUE,
    s3_bucket VARCHAR(100) NOT NULL,
    url TEXT NOT NULL,
    thumbnail_url TEXT,

    -- Video properties
    duration DECIMAL(10, 2), -- in seconds
    width INTEGER,
    height INTEGER,
    fps INTEGER,

    -- Timestamps
    captured_at TIMESTAMP WITH TIME ZONE,
    uploaded_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    uploaded_by UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,

    -- Metadata
    metadata JSONB,

    -- Processing status
    processing_status analysis_status NOT NULL DEFAULT 'pending',
    processed_at TIMESTAMP WITH TIME ZONE,

    -- Soft delete
    deleted_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_videos_project ON videos(project_id) WHERE deleted_at IS NULL;
CREATE INDEX idx_videos_uploaded_by ON videos(uploaded_by);
CREATE INDEX idx_videos_status ON videos(processing_status);
CREATE INDEX idx_videos_uploaded_at ON videos(uploaded_at DESC);

-- ----------------------------------------------------------------------------
-- Checklists Table
-- ----------------------------------------------------------------------------
CREATE TABLE checklists (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    industry industry_type NOT NULL,
    template_id UUID, -- Reference to industry template if created from template

    -- Progress tracking
    completed_count INTEGER NOT NULL DEFAULT 0,
    total_count INTEGER NOT NULL DEFAULT 0,
    completion_percentage DECIMAL(5, 2) NOT NULL DEFAULT 0.00,

    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP WITH TIME ZONE,

    -- Soft delete
    deleted_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_checklists_project ON checklists(project_id) WHERE deleted_at IS NULL;
CREATE INDEX idx_checklists_industry ON checklists(industry);
CREATE INDEX idx_checklists_template ON checklists(template_id);
CREATE INDEX idx_checklists_completion ON checklists(completion_percentage);

-- ----------------------------------------------------------------------------
-- Checklist Items Table
-- ----------------------------------------------------------------------------
CREATE TABLE checklist_items (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    checklist_id UUID NOT NULL REFERENCES checklists(id) ON DELETE CASCADE,

    -- Item details
    title VARCHAR(255) NOT NULL,
    description TEXT,
    item_order INTEGER NOT NULL,

    -- Completion tracking
    is_completed BOOLEAN NOT NULL DEFAULT false,
    completed_at TIMESTAMP WITH TIME ZONE,
    completed_by UUID REFERENCES users(id) ON DELETE SET NULL,
    completion_notes TEXT,

    -- Requirements
    requires_photo BOOLEAN NOT NULL DEFAULT false,
    requires_verification BOOLEAN NOT NULL DEFAULT false,

    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,

    -- Soft delete
    deleted_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_checklist_items_checklist ON checklist_items(checklist_id) WHERE deleted_at IS NULL;
CREATE INDEX idx_checklist_items_completed ON checklist_items(is_completed);
CREATE INDEX idx_checklist_items_order ON checklist_items(checklist_id, item_order);

-- ----------------------------------------------------------------------------
-- Checklist Item Photos (Many-to-Many)
-- ----------------------------------------------------------------------------
CREATE TABLE checklist_item_photos (
    checklist_item_id UUID NOT NULL REFERENCES checklist_items(id) ON DELETE CASCADE,
    photo_id UUID NOT NULL REFERENCES photos(id) ON DELETE CASCADE,
    attached_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    attached_by UUID REFERENCES users(id) ON DELETE SET NULL,
    PRIMARY KEY (checklist_item_id, photo_id)
);

CREATE INDEX idx_checklist_item_photos_item ON checklist_item_photos(checklist_item_id);
CREATE INDEX idx_checklist_item_photos_photo ON checklist_item_photos(photo_id);

-- ----------------------------------------------------------------------------
-- Industry Templates Table
-- ----------------------------------------------------------------------------
CREATE TABLE industry_templates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    industry industry_type NOT NULL UNIQUE,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    template_data JSONB NOT NULL, -- Array of checklist items
    is_default BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_industry_templates_industry ON industry_templates(industry);

-- ----------------------------------------------------------------------------
-- Reports Table
-- ----------------------------------------------------------------------------
CREATE TABLE reports (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    project_id UUID NOT NULL REFERENCES projects(id) ON DELETE CASCADE,

    -- Report details
    title VARCHAR(255) NOT NULL,
    type report_type NOT NULL,
    status report_status NOT NULL DEFAULT 'generating',

    -- Generated files
    pdf_s3_key VARCHAR(500),
    pdf_url TEXT,
    excel_s3_key VARCHAR(500),
    excel_url TEXT,

    -- Report data
    summary JSONB, -- Contains statistics and summary data
    included_photo_ids UUID[],

    -- Timestamps
    generated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    generated_by UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,

    -- Soft delete
    deleted_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_reports_project ON reports(project_id) WHERE deleted_at IS NULL;
CREATE INDEX idx_reports_type ON reports(type);
CREATE INDEX idx_reports_status ON reports(status);
CREATE INDEX idx_reports_generated_at ON reports(generated_at DESC);

-- ----------------------------------------------------------------------------
-- Audit Log Table
-- ----------------------------------------------------------------------------
CREATE TABLE audit_log (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    action VARCHAR(50) NOT NULL,
    resource_type VARCHAR(50) NOT NULL,
    resource_id UUID NOT NULL,
    changes JSONB,
    ip_address INET,
    user_agent TEXT,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_audit_log_user ON audit_log(user_id);
CREATE INDEX idx_audit_log_resource ON audit_log(resource_type, resource_id);
CREATE INDEX idx_audit_log_created_at ON audit_log(created_at DESC);

-- Partition by month for better performance
CREATE TABLE audit_log_2024_01 PARTITION OF audit_log
    FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');

-- ----------------------------------------------------------------------------
-- Webhooks Table
-- ----------------------------------------------------------------------------
CREATE TABLE webhooks (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    url TEXT NOT NULL,
    events TEXT[] NOT NULL, -- Array of event types to subscribe to
    secret VARCHAR(255) NOT NULL, -- For signature verification
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_webhooks_user ON webhooks(user_id);
CREATE INDEX idx_webhooks_active ON webhooks(is_active);

-- ----------------------------------------------------------------------------
-- Webhook Deliveries Table
-- ----------------------------------------------------------------------------
CREATE TABLE webhook_deliveries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    webhook_id UUID NOT NULL REFERENCES webhooks(id) ON DELETE CASCADE,
    event_type VARCHAR(50) NOT NULL,
    payload JSONB NOT NULL,
    response_status INTEGER,
    response_body TEXT,
    delivered_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    retry_count INTEGER NOT NULL DEFAULT 0
);

CREATE INDEX idx_webhook_deliveries_webhook ON webhook_deliveries(webhook_id);
CREATE INDEX idx_webhook_deliveries_created_at ON webhook_deliveries(created_at DESC);

-- ============================================================================
-- FUNCTIONS
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Update timestamp function
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- ----------------------------------------------------------------------------
-- Update project photo count
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION update_project_photo_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE projects
        SET photo_count = photo_count + 1
        WHERE id = NEW.project_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE projects
        SET photo_count = photo_count - 1
        WHERE id = OLD.project_id;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- ----------------------------------------------------------------------------
-- Update checklist completion
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION update_checklist_completion()
RETURNS TRIGGER AS $$
DECLARE
    completed INT;
    total INT;
BEGIN
    SELECT
        COUNT(*) FILTER (WHERE is_completed = true),
        COUNT(*)
    INTO completed, total
    FROM checklist_items
    WHERE checklist_id = COALESCE(NEW.checklist_id, OLD.checklist_id)
        AND deleted_at IS NULL;

    UPDATE checklists
    SET
        completed_count = completed,
        total_count = total,
        completion_percentage = CASE
            WHEN total > 0 THEN (completed::DECIMAL / total) * 100
            ELSE 0
        END,
        completed_at = CASE
            WHEN completed = total AND total > 0 THEN CURRENT_TIMESTAMP
            ELSE NULL
        END
    WHERE id = COALESCE(NEW.checklist_id, OLD.checklist_id);

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- ----------------------------------------------------------------------------
-- Update project completion
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION update_project_completion()
RETURNS TRIGGER AS $$
DECLARE
    avg_completion DECIMAL;
    checklist_cnt INTEGER;
BEGIN
    SELECT
        COALESCE(AVG(completion_percentage), 0),
        COUNT(*)
    INTO avg_completion, checklist_cnt
    FROM checklists
    WHERE project_id = COALESCE(NEW.project_id, OLD.project_id)
        AND deleted_at IS NULL;

    UPDATE projects
    SET
        completion_percentage = avg_completion,
        checklist_count = checklist_cnt
    WHERE id = COALESCE(NEW.project_id, OLD.project_id);

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- TRIGGERS
-- ============================================================================

-- Update timestamps
CREATE TRIGGER update_users_timestamp BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_projects_timestamp BEFORE UPDATE ON projects
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_checklists_timestamp BEFORE UPDATE ON checklists
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_checklist_items_timestamp BEFORE UPDATE ON checklist_items
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Update photo counts
CREATE TRIGGER update_project_photo_count_insert AFTER INSERT ON photos
    FOR EACH ROW EXECUTE FUNCTION update_project_photo_count();

CREATE TRIGGER update_project_photo_count_delete AFTER DELETE ON photos
    FOR EACH ROW EXECUTE FUNCTION update_project_photo_count();

-- Update checklist completion
CREATE TRIGGER update_checklist_completion_trigger
    AFTER INSERT OR UPDATE OR DELETE ON checklist_items
    FOR EACH ROW EXECUTE FUNCTION update_checklist_completion();

-- Update project completion
CREATE TRIGGER update_project_completion_trigger
    AFTER INSERT OR UPDATE OR DELETE ON checklists
    FOR EACH ROW EXECUTE FUNCTION update_project_completion();

-- ============================================================================
-- VIEWS
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Project summary view
-- ----------------------------------------------------------------------------
CREATE VIEW project_summary AS
SELECT
    p.id,
    p.name,
    p.industry,
    p.status,
    p.completion_percentage,
    p.photo_count,
    p.checklist_count,
    u.first_name || ' ' || u.last_name AS created_by_name,
    p.created_at,
    p.updated_at,
    COUNT(DISTINCT ph.id) FILTER (WHERE ph.analysis_status = 'completed') AS analyzed_photos_count,
    COUNT(DISTINCT c.id) FILTER (WHERE c.completed_at IS NOT NULL) AS completed_checklists_count
FROM projects p
LEFT JOIN users u ON p.created_by = u.id
LEFT JOIN photos ph ON p.id = ph.project_id AND ph.deleted_at IS NULL
LEFT JOIN checklists c ON p.id = c.project_id AND c.deleted_at IS NULL
WHERE p.deleted_at IS NULL
GROUP BY p.id, p.name, p.industry, p.status, p.completion_percentage,
         p.photo_count, p.checklist_count, u.first_name, u.last_name,
         p.created_at, p.updated_at;

-- ============================================================================
-- SAMPLE DATA (for development)
-- ============================================================================

-- Insert default industry templates
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('roofing', 'Standard Roofing Checklist', 'Default checklist for roofing projects',
'[
  {"title": "Initial Inspection", "description": "Inspect roof condition", "order": 1, "requires_photo": true},
  {"title": "Remove Old Shingles", "description": "Remove existing roofing materials", "order": 2, "requires_photo": true},
  {"title": "Check Decking", "description": "Inspect and repair roof decking", "order": 3, "requires_photo": true},
  {"title": "Install Underlayment", "description": "Install roof underlayment", "order": 4, "requires_photo": true},
  {"title": "Install New Shingles", "description": "Install new roofing shingles", "order": 5, "requires_photo": true},
  {"title": "Final Inspection", "description": "Final quality check", "order": 6, "requires_photo": true}
]'::jsonb),
('hvac', 'HVAC Installation Checklist', 'Default checklist for HVAC projects',
'[
  {"title": "Site Assessment", "description": "Assess installation site", "order": 1, "requires_photo": true},
  {"title": "Remove Old System", "description": "Remove existing HVAC system", "order": 2, "requires_photo": true},
  {"title": "Install New Unit", "description": "Install new HVAC unit", "order": 3, "requires_photo": true},
  {"title": "Connect Ductwork", "description": "Connect and seal ductwork", "order": 4, "requires_photo": true},
  {"title": "System Testing", "description": "Test system operation", "order": 5, "requires_verification": true},
  {"title": "Customer Walkthrough", "description": "Explain system to customer", "order": 6, "requires_verification": true}
]'::jsonb);

-- ============================================================================
-- INDEXES FOR PERFORMANCE
-- ============================================================================

-- Composite indexes for common queries
CREATE INDEX idx_photos_project_status ON photos(project_id, analysis_status)
    WHERE deleted_at IS NULL;

CREATE INDEX idx_checklist_items_checklist_completed
    ON checklist_items(checklist_id, is_completed)
    WHERE deleted_at IS NULL;

-- ============================================================================
-- GRANTS (adjust based on your user setup)
-- ============================================================================

-- Grant permissions to application user
-- GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO app_user;
-- GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO app_user;

-- ============================================================================
-- END OF SCHEMA
-- ============================================================================
