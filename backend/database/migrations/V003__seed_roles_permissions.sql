-- ============================================================================
-- CompanyCam Project Management - User Roles and Permissions Seed Data
-- Version: V003
-- Description: Seeds default user roles with their associated permissions
-- ============================================================================

-- This migration creates a mapping of default permissions for each user role
-- Note: Permissions are granted when users are created, not stored separately

-- ============================================================================
-- ROLE PERMISSION MAPPINGS (for documentation and reference)
-- ============================================================================

-- Admin Role Permissions:
-- - create_project
-- - delete_project
-- - upload_photo
-- - delete_photo
-- - create_checklist
-- - complete_checklist
-- - generate_report
-- - manage_users

-- Project Manager Role Permissions:
-- - create_project
-- - upload_photo
-- - delete_photo
-- - create_checklist
-- - complete_checklist
-- - generate_report

-- Field Technician Role Permissions:
-- - upload_photo
-- - create_checklist
-- - complete_checklist

-- Viewer Role Permissions:
-- - (read-only access, no special permissions)

-- ============================================================================
-- Create a helper function to grant default permissions to a user
-- ============================================================================

CREATE OR REPLACE FUNCTION grant_default_permissions(
    p_user_id UUID,
    p_role user_role
)
RETURNS VOID AS $$
BEGIN
    -- Delete existing permissions
    DELETE FROM user_permissions WHERE user_id = p_user_id;

    -- Grant permissions based on role
    CASE p_role
        WHEN 'admin' THEN
            INSERT INTO user_permissions (user_id, permission, granted_by)
            VALUES
                (p_user_id, 'create_project', NULL),
                (p_user_id, 'delete_project', NULL),
                (p_user_id, 'upload_photo', NULL),
                (p_user_id, 'delete_photo', NULL),
                (p_user_id, 'create_checklist', NULL),
                (p_user_id, 'complete_checklist', NULL),
                (p_user_id, 'generate_report', NULL),
                (p_user_id, 'manage_users', NULL);

        WHEN 'project_manager' THEN
            INSERT INTO user_permissions (user_id, permission, granted_by)
            VALUES
                (p_user_id, 'create_project', NULL),
                (p_user_id, 'upload_photo', NULL),
                (p_user_id, 'delete_photo', NULL),
                (p_user_id, 'create_checklist', NULL),
                (p_user_id, 'complete_checklist', NULL),
                (p_user_id, 'generate_report', NULL);

        WHEN 'field_technician' THEN
            INSERT INTO user_permissions (user_id, permission, granted_by)
            VALUES
                (p_user_id, 'upload_photo', NULL),
                (p_user_id, 'create_checklist', NULL),
                (p_user_id, 'complete_checklist', NULL);

        WHEN 'viewer' THEN
            -- Viewers have no special permissions (read-only)
            NULL;
    END CASE;
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- Create trigger to automatically grant permissions on user creation
-- ============================================================================

CREATE OR REPLACE FUNCTION auto_grant_permissions()
RETURNS TRIGGER AS $$
BEGIN
    PERFORM grant_default_permissions(NEW.id, NEW.role);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_auto_grant_permissions
    AFTER INSERT ON users
    FOR EACH ROW
    EXECUTE FUNCTION auto_grant_permissions();

-- ============================================================================
-- Create trigger to update permissions on role change
-- ============================================================================

CREATE OR REPLACE FUNCTION update_permissions_on_role_change()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.role != OLD.role THEN
        PERFORM grant_default_permissions(NEW.id, NEW.role);
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_permissions_on_role_change
    AFTER UPDATE OF role ON users
    FOR EACH ROW
    EXECUTE FUNCTION update_permissions_on_role_change();

-- ============================================================================
-- Create view for easy permission checking
-- ============================================================================

CREATE OR REPLACE VIEW user_permissions_view AS
SELECT
    u.id AS user_id,
    u.email,
    u.first_name,
    u.last_name,
    u.role,
    u.company_name,
    u.is_active,
    array_agg(up.permission ORDER BY up.permission) AS permissions,
    u.created_at,
    u.last_login_at
FROM users u
LEFT JOIN user_permissions up ON u.id = up.user_id
GROUP BY u.id, u.email, u.first_name, u.last_name, u.role,
         u.company_name, u.is_active, u.created_at, u.last_login_at;

-- ============================================================================
-- Helper function to check if a user has a specific permission
-- ============================================================================

CREATE OR REPLACE FUNCTION user_has_permission(
    p_user_id UUID,
    p_permission permission_type
)
RETURNS BOOLEAN AS $$
DECLARE
    has_perm BOOLEAN;
BEGIN
    SELECT EXISTS (
        SELECT 1
        FROM user_permissions
        WHERE user_id = p_user_id
        AND permission = p_permission
    ) INTO has_perm;

    RETURN has_perm;
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- Helper function to check if a user has any of the specified permissions
-- ============================================================================

CREATE OR REPLACE FUNCTION user_has_any_permission(
    p_user_id UUID,
    p_permissions permission_type[]
)
RETURNS BOOLEAN AS $$
DECLARE
    has_perm BOOLEAN;
BEGIN
    SELECT EXISTS (
        SELECT 1
        FROM user_permissions
        WHERE user_id = p_user_id
        AND permission = ANY(p_permissions)
    ) INTO has_perm;

    RETURN has_perm;
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- Helper function to get all permissions for a user
-- ============================================================================

CREATE OR REPLACE FUNCTION get_user_permissions(
    p_user_id UUID
)
RETURNS TABLE (
    permission permission_type,
    granted_at TIMESTAMP WITH TIME ZONE,
    granted_by_email VARCHAR
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        up.permission,
        up.granted_at,
        u.email AS granted_by_email
    FROM user_permissions up
    LEFT JOIN users u ON up.granted_by = u.id
    WHERE up.user_id = p_user_id
    ORDER BY up.permission;
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- Create a table to store role descriptions (for documentation)
-- ============================================================================

CREATE TABLE role_descriptions (
    role user_role PRIMARY KEY,
    display_name VARCHAR(100) NOT NULL,
    description TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO role_descriptions (role, display_name, description) VALUES
('admin', 'Administrator', 'Full system access with ability to manage users, projects, and all system features. Can delete projects and manage user accounts.'),
('project_manager', 'Project Manager', 'Can create and manage projects, upload and delete photos, create checklists, and generate reports. Cannot manage users or delete projects.'),
('field_technician', 'Field Technician', 'Can upload photos and complete checklists for assigned projects. Cannot create or delete projects or manage users.'),
('viewer', 'Viewer', 'Read-only access to view projects, photos, and reports. Cannot make any modifications to the system.');

-- ============================================================================
-- Create a table to store permission descriptions (for documentation)
-- ============================================================================

CREATE TABLE permission_descriptions (
    permission permission_type PRIMARY KEY,
    display_name VARCHAR(100) NOT NULL,
    description TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO permission_descriptions (permission, display_name, description) VALUES
('create_project', 'Create Project', 'Ability to create new projects in the system'),
('delete_project', 'Delete Project', 'Ability to delete existing projects (admin only)'),
('upload_photo', 'Upload Photo', 'Ability to upload photos to projects'),
('delete_photo', 'Delete Photo', 'Ability to delete photos from projects'),
('create_checklist', 'Create Checklist', 'Ability to create checklists for projects'),
('complete_checklist', 'Complete Checklist', 'Ability to mark checklist items as completed'),
('generate_report', 'Generate Report', 'Ability to generate project reports'),
('manage_users', 'Manage Users', 'Ability to create, modify, and delete user accounts (admin only)');

-- ============================================================================
-- END OF ROLES AND PERMISSIONS SEED DATA
-- ============================================================================
