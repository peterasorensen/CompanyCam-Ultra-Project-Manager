-- ============================================================================
-- CompanyCam Project Management - Development Sample Data
-- Version: V004
-- Description: Seeds sample data for development and testing purposes
-- WARNING: DO NOT RUN IN PRODUCTION!
-- ============================================================================

-- ============================================================================
-- Sample Users
-- ============================================================================

-- Password for all test users: 'Password123!' (hashed with bcrypt)
-- Hash: $2a$10$YourHashedPasswordHere (replace with actual bcrypt hash)

-- Admin User
INSERT INTO users (id, email, password_hash, first_name, last_name, phone, company_name, role, is_active, email_verified)
VALUES
    ('550e8400-e29b-41d4-a716-446655440000', 'admin@companycam.com', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'John', 'Admin', '+15551234567', 'CompanyCam Demo', 'admin', true, true),
    ('550e8400-e29b-41d4-a716-446655440001', 'pm@companycam.com', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'Sarah', 'Manager', '+15551234568', 'Elite Roofing Co', 'project_manager', true, true),
    ('550e8400-e29b-41d4-a716-446655440002', 'tech@companycam.com', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'Mike', 'Johnson', '+15551234569', 'Elite Roofing Co', 'field_technician', true, true),
    ('550e8400-e29b-41d4-a716-446655440003', 'viewer@companycam.com', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'Lisa', 'Viewer', '+15551234570', 'Elite Roofing Co', 'viewer', true, true),
    ('550e8400-e29b-41d4-a716-446655440004', 'tech2@companycam.com', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'Carlos', 'Rodriguez', '+15551234571', 'Precision HVAC', 'field_technician', true, true),
    ('550e8400-e29b-41d4-a716-446655440005', 'pm2@companycam.com', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'Emily', 'Chen', '+15551234572', 'SolarTech Solutions', 'project_manager', true, true);

-- Note: Permissions are automatically granted by the trigger created in V003

-- ============================================================================
-- Sample Projects
-- ============================================================================

INSERT INTO projects (id, name, description, industry, status, street_address, city, state, zip_code, latitude, longitude, created_by, created_at)
VALUES
    -- Roofing Projects
    ('650e8400-e29b-41d4-a716-446655440000', 'Johnson Residence Roof Replacement', 'Complete roof replacement with architectural shingles. Hail damage from recent storm.', 'roofing', 'active', '123 Oak Street', 'Denver', 'CO', '80202', 39.7392, -104.9903, '550e8400-e29b-41d4-a716-446655440001', NOW() - INTERVAL '5 days'),

    ('650e8400-e29b-41d4-a716-446655440001', 'Commercial Building Roof Repair', 'TPO membrane repair and inspection for warehouse facility.', 'roofing', 'active', '456 Industrial Blvd', 'Aurora', 'CO', '80010', 39.7294, -104.8319, '550e8400-e29b-41d4-a716-446655440001', NOW() - INTERVAL '3 days'),

    ('650e8400-e29b-41d4-a716-446655440002', 'Historic Home Restoration', 'Cedar shake roof restoration on 1920s craftsman home.', 'roofing', 'completed', '789 Heritage Lane', 'Boulder', 'CO', '80302', 40.0150, -105.2705, '550e8400-e29b-41d4-a716-446655440001', NOW() - INTERVAL '30 days'),

    -- HVAC Projects
    ('650e8400-e29b-41d4-a716-446655440003', 'Smith Residence HVAC Upgrade', 'Replace 20-year-old system with high-efficiency heat pump.', 'hvac', 'active', '321 Maple Drive', 'Lakewood', 'CO', '80226', 39.7047, -105.0814, '550e8400-e29b-41d4-a716-446655440004', NOW() - INTERVAL '2 days'),

    ('650e8400-e29b-41d4-a716-446655440004', 'Office Building Climate Control', 'Multi-zone HVAC installation for new office space.', 'hvac', 'active', '555 Business Park Dr', 'Denver', 'CO', '80202', 39.7392, -104.9903, '550e8400-e29b-41d4-a716-446655440004', NOW() - INTERVAL '7 days'),

    -- Solar Projects
    ('650e8400-e29b-41d4-a716-446655440005', 'Residential Solar Array Installation', '8.5 kW solar panel system with battery backup.', 'solar', 'active', '999 Sunshine Terrace', 'Highlands Ranch', 'CO', '80129', 39.5539, -104.9697, '550e8400-e29b-41d4-a716-446655440005', NOW() - INTERVAL '4 days'),

    -- Restoration Project
    ('650e8400-e29b-41d4-a716-446655440006', 'Water Damage Restoration - 1st Floor', 'Emergency water extraction and restoration after pipe burst.', 'restoration', 'active', '777 River Road', 'Englewood', 'CO', '80110', 39.6478, -104.9880, '550e8400-e29b-41d4-a716-446655440001', NOW() - INTERVAL '1 day'),

    -- Landscaping Project
    ('650e8400-e29b-41d4-a716-446655440007', 'Park Landscaping Renovation', 'Complete landscape redesign with xeriscaping.', 'landscaping', 'on_hold', '111 Park Avenue', 'Littleton', 'CO', '80120', 39.6133, -105.0166, '550e8400-e29b-41d4-a716-446655440001', NOW() - INTERVAL '10 days'),

    -- Completed Project
    ('650e8400-e29b-41d4-a716-446655440008', 'Anderson Kitchen Remodel', 'Full kitchen renovation including electrical and plumbing.', 'general_contracting', 'completed', '234 Elm Street', 'Denver', 'CO', '80203', 39.7392, -104.9903, '550e8400-e29b-41d4-a716-446655440001', NOW() - INTERVAL '45 days');

-- ============================================================================
-- Sample Checklists (using industry templates)
-- ============================================================================

-- Get template IDs first, then create checklists
INSERT INTO checklists (id, project_id, name, description, industry, template_id, created_at)
SELECT
    '750e8400-e29b-41d4-a716-446655440000',
    '650e8400-e29b-41d4-a716-446655440000',
    'Roof Replacement Checklist',
    'Standard checklist for Johnson residence roof project',
    'roofing',
    id,
    NOW() - INTERVAL '5 days'
FROM industry_templates WHERE industry = 'roofing';

INSERT INTO checklists (id, project_id, name, description, industry, template_id, created_at)
SELECT
    '750e8400-e29b-41d4-a716-446655440001',
    '650e8400-e29b-41d4-a716-446655440003',
    'HVAC Installation Checklist',
    'Heat pump installation for Smith residence',
    'hvac',
    id,
    NOW() - INTERVAL '2 days'
FROM industry_templates WHERE industry = 'hvac';

INSERT INTO checklists (id, project_id, name, description, industry, template_id, created_at)
SELECT
    '750e8400-e29b-41d4-a716-446655440002',
    '650e8400-e29b-41d4-a716-446655440005',
    'Solar Installation Checklist',
    'Solar array installation checklist',
    'solar',
    id,
    NOW() - INTERVAL '4 days'
FROM industry_templates WHERE industry = 'solar';

-- ============================================================================
-- Sample Checklist Items
-- ============================================================================

-- Roofing checklist items (from template)
INSERT INTO checklist_items (checklist_id, title, description, item_order, is_completed, completed_at, completed_by, requires_photo, requires_verification)
VALUES
    ('750e8400-e29b-41d4-a716-446655440000', 'Initial Roof Inspection', 'Document current roof condition, identify damage areas, and take comprehensive photos', 1, true, NOW() - INTERVAL '5 days', '550e8400-e29b-41d4-a716-446655440002', true, false),
    ('750e8400-e29b-41d4-a716-446655440000', 'Safety Setup', 'Install safety barriers, scaffolding, and warning signs', 2, true, NOW() - INTERVAL '5 days', '550e8400-e29b-41d4-a716-446655440002', true, true),
    ('750e8400-e29b-41d4-a716-446655440000', 'Remove Old Shingles', 'Strip existing roofing materials and dispose properly', 3, true, NOW() - INTERVAL '4 days', '550e8400-e29b-41d4-a716-446655440002', true, false),
    ('750e8400-e29b-41d4-a716-446655440000', 'Inspect Roof Decking', 'Check for damaged plywood or structural issues, repair as needed', 4, true, NOW() - INTERVAL '4 days', '550e8400-e29b-41d4-a716-446655440002', true, true),
    ('750e8400-e29b-41d4-a716-446655440000', 'Install Underlayment', 'Apply ice and water shield, felt paper, or synthetic underlayment', 5, true, NOW() - INTERVAL '3 days', '550e8400-e29b-41d4-a716-446655440002', true, false),
    ('750e8400-e29b-41d4-a716-446655440000', 'Install Drip Edge', 'Install metal drip edge along eaves and rakes', 6, true, NOW() - INTERVAL '3 days', '550e8400-e29b-41d4-a716-446655440002', true, false),
    ('750e8400-e29b-41d4-a716-446655440000', 'Install New Shingles', 'Install new roofing shingles according to manufacturer specifications', 7, false, NULL, NULL, true, false),
    ('750e8400-e29b-41d4-a716-446655440000', 'Install Ridge Vents', 'Install ridge vents and caps for proper ventilation', 8, false, NULL, NULL, true, true),
    ('750e8400-e29b-41d4-a716-446655440000', 'Flashing Installation', 'Install flashing around chimneys, vents, and valleys', 9, false, NULL, NULL, true, true),
    ('750e8400-e29b-41d4-a716-446655440000', 'Clean Up and Disposal', 'Remove all debris, nails, and materials from property', 10, false, NULL, NULL, true, false),
    ('750e8400-e29b-41d4-a716-446655440000', 'Final Inspection', 'Conduct final quality check and customer walkthrough', 11, false, NULL, NULL, true, true);

-- HVAC checklist items
INSERT INTO checklist_items (checklist_id, title, description, item_order, is_completed, completed_at, completed_by, requires_photo, requires_verification)
VALUES
    ('750e8400-e29b-41d4-a716-446655440001', 'Site Assessment', 'Assess installation location and measure space requirements', 1, true, NOW() - INTERVAL '2 days', '550e8400-e29b-41d4-a716-446655440004', true, false),
    ('750e8400-e29b-41d4-a716-446655440001', 'Load Calculation', 'Verify proper system sizing for space', 2, true, NOW() - INTERVAL '2 days', '550e8400-e29b-41d4-a716-446655440004', false, true),
    ('750e8400-e29b-41d4-a716-446655440001', 'Remove Old System', 'Safely remove existing HVAC equipment and refrigerant', 3, true, NOW() - INTERVAL '1 day', '550e8400-e29b-41d4-a716-446655440004', true, false),
    ('750e8400-e29b-41d4-a716-446655440001', 'Install Indoor Unit', 'Mount and secure indoor air handler or furnace', 4, false, NULL, NULL, true, true),
    ('750e8400-e29b-41d4-a716-446655440001', 'Install Outdoor Unit', 'Position and level outdoor condenser unit', 5, false, NULL, NULL, true, true),
    ('750e8400-e29b-41d4-a716-446655440001', 'Connect Ductwork', 'Connect and seal all ductwork connections', 6, false, NULL, NULL, true, false),
    ('750e8400-e29b-41d4-a716-446655440001', 'Install Refrigerant Lines', 'Install and insulate refrigerant line sets', 7, false, NULL, NULL, true, true),
    ('750e8400-e29b-41d4-a716-446655440001', 'Electrical Connections', 'Wire units and install thermostat', 8, false, NULL, NULL, true, true),
    ('750e8400-e29b-41d4-a716-446655440001', 'System Testing', 'Test system operation, airflow, and temperature differentials', 9, false, NULL, NULL, false, true),
    ('750e8400-e29b-41d4-a716-446655440001', 'Customer Training', 'Explain system operation and maintenance to customer', 10, false, NULL, NULL, false, true);

-- Solar checklist items
INSERT INTO checklist_items (checklist_id, title, description, item_order, is_completed, completed_at, completed_by, requires_photo, requires_verification)
VALUES
    ('750e8400-e29b-41d4-a716-446655440002', 'Roof Inspection', 'Verify roof condition and structural integrity', 1, true, NOW() - INTERVAL '4 days', '550e8400-e29b-41d4-a716-446655440005', true, true),
    ('750e8400-e29b-41d4-a716-446655440002', 'Layout Planning', 'Mark panel placement and mounting locations', 2, true, NOW() - INTERVAL '4 days', '550e8400-e29b-41d4-a716-446655440005', true, false),
    ('750e8400-e29b-41d4-a716-446655440002', 'Install Mounting Rails', 'Attach mounting rails and flashing to roof', 3, true, NOW() - INTERVAL '3 days', '550e8400-e29b-41d4-a716-446655440005', true, true),
    ('750e8400-e29b-41d4-a716-446655440002', 'Panel Installation', 'Mount solar panels to racking system', 4, false, NULL, NULL, true, false),
    ('750e8400-e29b-41d4-a716-446655440002', 'Electrical Wiring', 'Wire panels in series/parallel configuration', 5, false, NULL, NULL, true, true),
    ('750e8400-e29b-41d4-a716-446655440002', 'Install Inverter', 'Mount and wire inverter system', 6, false, NULL, NULL, true, true),
    ('750e8400-e29b-41d4-a716-446655440002', 'Install Monitoring System', 'Set up production monitoring equipment', 7, false, NULL, NULL, true, false),
    ('750e8400-e29b-41d4-a716-446655440002', 'System Testing', 'Test all electrical connections and system output', 8, false, NULL, NULL, false, true),
    ('750e8400-e29b-41d4-a716-446655440002', 'Inspection Approval', 'Pass local electrical and building inspections', 9, false, NULL, NULL, true, true),
    ('750e8400-e29b-41d4-a716-446655440002', 'System Activation', 'Activate system and verify production', 10, false, NULL, NULL, false, true);

-- ============================================================================
-- Sample Photos (metadata only - no actual images)
-- ============================================================================

INSERT INTO photos (id, project_id, file_name, file_size, mime_type, s3_key, s3_bucket, url, thumbnail_url, width, height, uploaded_by, captured_at, analysis_status)
VALUES
    ('850e8400-e29b-41d4-a716-446655440000', '650e8400-e29b-41d4-a716-446655440000', 'roof-damage-overview.jpg', 2457600, 'image/jpeg', 'projects/650e8400-e29b-41d4-a716-446655440000/roof-damage-overview.jpg', 'companycam-dev-photos', 'https://s3.amazonaws.com/companycam-dev-photos/projects/650e8400-e29b-41d4-a716-446655440000/roof-damage-overview.jpg', 'https://s3.amazonaws.com/companycam-dev-photos/projects/650e8400-e29b-41d4-a716-446655440000/thumb-roof-damage-overview.jpg', 4032, 3024, '550e8400-e29b-41d4-a716-446655440002', NOW() - INTERVAL '5 days', 'completed'),

    ('850e8400-e29b-41d4-a716-446655440001', '650e8400-e29b-41d4-a716-446655440000', 'hail-damage-closeup.jpg', 1843200, 'image/jpeg', 'projects/650e8400-e29b-41d4-a716-446655440000/hail-damage-closeup.jpg', 'companycam-dev-photos', 'https://s3.amazonaws.com/companycam-dev-photos/projects/650e8400-e29b-41d4-a716-446655440000/hail-damage-closeup.jpg', 'https://s3.amazonaws.com/companycam-dev-photos/projects/650e8400-e29b-41d4-a716-446655440000/thumb-hail-damage-closeup.jpg', 3024, 4032, '550e8400-e29b-41d4-a716-446655440002', NOW() - INTERVAL '5 days', 'completed'),

    ('850e8400-e29b-41d4-a716-446655440002', '650e8400-e29b-41d4-a716-446655440000', 'old-shingles-removal.jpg', 3145728, 'image/jpeg', 'projects/650e8400-e29b-41d4-a716-446655440000/old-shingles-removal.jpg', 'companycam-dev-photos', 'https://s3.amazonaws.com/companycam-dev-photos/projects/650e8400-e29b-41d4-a716-446655440000/old-shingles-removal.jpg', 'https://s3.amazonaws.com/companycam-dev-photos/projects/650e8400-e29b-41d4-a716-446655440000/thumb-old-shingles-removal.jpg', 4032, 3024, '550e8400-e29b-41d4-a716-446655440002', NOW() - INTERVAL '4 days', 'completed'),

    ('850e8400-e29b-41d4-a716-446655440003', '650e8400-e29b-41d4-a716-446655440003', 'old-hvac-unit.jpg', 2097152, 'image/jpeg', 'projects/650e8400-e29b-41d4-a716-446655440003/old-hvac-unit.jpg', 'companycam-dev-photos', 'https://s3.amazonaws.com/companycam-dev-photos/projects/650e8400-e29b-41d4-a716-446655440003/old-hvac-unit.jpg', 'https://s3.amazonaws.com/companycam-dev-photos/projects/650e8400-e29b-41d4-a716-446655440003/thumb-old-hvac-unit.jpg', 3024, 4032, '550e8400-e29b-41d4-a716-446655440004', NOW() - INTERVAL '2 days', 'pending'),

    ('850e8400-e29b-41d4-a716-446655440004', '650e8400-e29b-41d4-a716-446655440005', 'roof-measurement.jpg', 2621440, 'image/jpeg', 'projects/650e8400-e29b-41d4-a716-446655440005/roof-measurement.jpg', 'companycam-dev-photos', 'https://s3.amazonaws.com/companycam-dev-photos/projects/650e8400-e29b-41d4-a716-446655440005/roof-measurement.jpg', 'https://s3.amazonaws.com/companycam-dev-photos/projects/650e8400-e29b-41d4-a716-446655440005/thumb-roof-measurement.jpg', 4032, 3024, '550e8400-e29b-41d4-a716-446655440005', NOW() - INTERVAL '4 days', 'processing');

-- Update AI analysis for completed photos
UPDATE photos SET
    ai_analysis = '{
        "damage_detection": {
            "has_damage": true,
            "damage_types": ["hail_impact", "missing_shingles"],
            "severity": "moderate",
            "affected_areas": [
                {"type": "hail_impact", "confidence": 0.92, "location": "north_slope"},
                {"type": "missing_shingles", "confidence": 0.87, "location": "ridge"}
            ]
        },
        "material_detection": {
            "materials": [
                {"type": "shingles", "material": "asphalt_architectural", "condition": "poor", "confidence": 0.95}
            ]
        },
        "confidence_score": 0.89
    }'::jsonb,
    analyzed_at = NOW() - INTERVAL '5 days'
WHERE id = '850e8400-e29b-41d4-a716-446655440000';

UPDATE photos SET
    ai_analysis = '{
        "damage_detection": {
            "has_damage": true,
            "damage_types": ["hail_impact"],
            "severity": "severe",
            "affected_areas": [
                {"type": "hail_impact", "confidence": 0.96, "location": "shingle_surface", "size_inches": 1.5}
            ]
        },
        "material_detection": {
            "materials": [
                {"type": "shingles", "material": "asphalt_3tab", "condition": "damaged", "confidence": 0.94}
            ]
        },
        "confidence_score": 0.95
    }'::jsonb,
    analyzed_at = NOW() - INTERVAL '5 days'
WHERE id = '850e8400-e29b-41d4-a716-446655440001';

UPDATE photos SET
    ai_analysis = '{
        "damage_detection": {
            "has_damage": false,
            "damage_types": [],
            "severity": null
        },
        "material_detection": {
            "materials": [
                {"type": "shingles", "material": "asphalt_3tab", "condition": "removed", "confidence": 0.88},
                {"type": "plywood", "material": "roof_decking", "condition": "good", "confidence": 0.91}
            ]
        },
        "work_progress": {
            "phase": "demolition",
            "completion_percent": 60
        },
        "confidence_score": 0.86
    }'::jsonb,
    analyzed_at = NOW() - INTERVAL '4 days'
WHERE id = '850e8400-e29b-41d4-a716-446655440002';

-- ============================================================================
-- Sample Audit Log Entries
-- ============================================================================

INSERT INTO audit_log (user_id, action, resource_type, resource_id, changes, ip_address, created_at)
VALUES
    ('550e8400-e29b-41d4-a716-446655440001', 'create', 'project', '650e8400-e29b-41d4-a716-446655440000', '{"name": "Johnson Residence Roof Replacement", "industry": "roofing"}'::jsonb, '192.168.1.100', NOW() - INTERVAL '5 days'),
    ('550e8400-e29b-41d4-a716-446655440002', 'upload', 'photo', '850e8400-e29b-41d4-a716-446655440000', '{"file_name": "roof-damage-overview.jpg", "project_id": "650e8400-e29b-41d4-a716-446655440000"}'::jsonb, '192.168.1.101', NOW() - INTERVAL '5 days'),
    ('550e8400-e29b-41d4-a716-446655440002', 'complete', 'checklist_item', '750e8400-e29b-41d4-a716-446655440000', '{"title": "Initial Roof Inspection", "completed": true}'::jsonb, '192.168.1.101', NOW() - INTERVAL '5 days'),
    ('550e8400-e29b-41d4-a716-446655440004', 'create', 'project', '650e8400-e29b-41d4-a716-446655440003', '{"name": "Smith Residence HVAC Upgrade", "industry": "hvac"}'::jsonb, '192.168.1.102', NOW() - INTERVAL '2 days');

-- ============================================================================
-- NOTES FOR DEVELOPERS
-- ============================================================================

-- Test user credentials:
-- admin@companycam.com / Password123! (Admin)
-- pm@companycam.com / Password123! (Project Manager)
-- tech@companycam.com / Password123! (Field Technician)
-- viewer@companycam.com / Password123! (Viewer)

-- Sample data includes:
-- - 6 test users (1 admin, 2 PMs, 2 techs, 1 viewer)
-- - 9 projects across various industries
-- - 3 checklists with items at different completion stages
-- - 5 sample photos with AI analysis data
-- - Audit log entries for tracking

-- To reset development data, simply rollback this migration and re-run it

-- ============================================================================
-- END OF DEVELOPMENT SAMPLE DATA
-- ============================================================================
