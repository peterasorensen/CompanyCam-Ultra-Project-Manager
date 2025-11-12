-- ============================================================================
-- CompanyCam Project Management - Industry Templates Seed Data
-- Version: V002
-- Description: Seeds all 19 industry templates with default checklists
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Roofing Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('roofing', 'Standard Roofing Checklist', 'Complete checklist for roofing projects from inspection to final cleanup',
'[
  {"title": "Initial Roof Inspection", "description": "Document current roof condition, identify damage areas, and take comprehensive photos", "order": 1, "requires_photo": true, "requires_verification": false},
  {"title": "Safety Setup", "description": "Install safety barriers, scaffolding, and warning signs", "order": 2, "requires_photo": true, "requires_verification": true},
  {"title": "Remove Old Shingles", "description": "Strip existing roofing materials and dispose properly", "order": 3, "requires_photo": true, "requires_verification": false},
  {"title": "Inspect Roof Decking", "description": "Check for damaged plywood or structural issues, repair as needed", "order": 4, "requires_photo": true, "requires_verification": true},
  {"title": "Install Underlayment", "description": "Apply ice and water shield, felt paper, or synthetic underlayment", "order": 5, "requires_photo": true, "requires_verification": false},
  {"title": "Install Drip Edge", "description": "Install metal drip edge along eaves and rakes", "order": 6, "requires_photo": true, "requires_verification": false},
  {"title": "Install New Shingles", "description": "Install new roofing shingles according to manufacturer specifications", "order": 7, "requires_photo": true, "requires_verification": false},
  {"title": "Install Ridge Vents", "description": "Install ridge vents and caps for proper ventilation", "order": 8, "requires_photo": true, "requires_verification": true},
  {"title": "Flashing Installation", "description": "Install flashing around chimneys, vents, and valleys", "order": 9, "requires_photo": true, "requires_verification": true},
  {"title": "Clean Up and Disposal", "description": "Remove all debris, nails, and materials from property", "order": 10, "requires_photo": true, "requires_verification": false},
  {"title": "Final Inspection", "description": "Conduct final quality check and customer walkthrough", "order": 11, "requires_photo": true, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- Restoration Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('restoration', 'Disaster Restoration Checklist', 'Comprehensive checklist for disaster restoration projects',
'[
  {"title": "Initial Damage Assessment", "description": "Document all damage with photos and detailed notes", "order": 1, "requires_photo": true, "requires_verification": true},
  {"title": "Emergency Mitigation", "description": "Perform emergency water extraction, boarding, or tarping", "order": 2, "requires_photo": true, "requires_verification": false},
  {"title": "Moisture Mapping", "description": "Map affected areas and document moisture readings", "order": 3, "requires_photo": true, "requires_verification": true},
  {"title": "Content Documentation", "description": "Inventory and photograph damaged contents", "order": 4, "requires_photo": true, "requires_verification": false},
  {"title": "Demolition", "description": "Remove damaged materials (drywall, flooring, insulation)", "order": 5, "requires_photo": true, "requires_verification": false},
  {"title": "Antimicrobial Treatment", "description": "Apply antimicrobial solutions to prevent mold growth", "order": 6, "requires_photo": true, "requires_verification": true},
  {"title": "Drying Process", "description": "Set up and monitor dehumidifiers and air movers", "order": 7, "requires_photo": true, "requires_verification": true},
  {"title": "Reconstruction", "description": "Rebuild affected areas to pre-loss condition", "order": 8, "requires_photo": true, "requires_verification": false},
  {"title": "Final Cleaning", "description": "Deep clean all affected areas", "order": 9, "requires_photo": true, "requires_verification": false},
  {"title": "Final Inspection", "description": "Complete final inspection and obtain customer approval", "order": 10, "requires_photo": true, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- HVAC Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('hvac', 'HVAC Installation Checklist', 'Standard checklist for HVAC system installation',
'[
  {"title": "Site Assessment", "description": "Assess installation location and measure space requirements", "order": 1, "requires_photo": true, "requires_verification": false},
  {"title": "Load Calculation", "description": "Verify proper system sizing for space", "order": 2, "requires_photo": false, "requires_verification": true},
  {"title": "Remove Old System", "description": "Safely remove existing HVAC equipment and refrigerant", "order": 3, "requires_photo": true, "requires_verification": false},
  {"title": "Install Indoor Unit", "description": "Mount and secure indoor air handler or furnace", "order": 4, "requires_photo": true, "requires_verification": true},
  {"title": "Install Outdoor Unit", "description": "Position and level outdoor condenser unit", "order": 5, "requires_photo": true, "requires_verification": true},
  {"title": "Connect Ductwork", "description": "Connect and seal all ductwork connections", "order": 6, "requires_photo": true, "requires_verification": false},
  {"title": "Install Refrigerant Lines", "description": "Install and insulate refrigerant line sets", "order": 7, "requires_photo": true, "requires_verification": true},
  {"title": "Electrical Connections", "description": "Wire units and install thermostat", "order": 8, "requires_photo": true, "requires_verification": true},
  {"title": "System Testing", "description": "Test system operation, airflow, and temperature differentials", "order": 9, "requires_photo": false, "requires_verification": true},
  {"title": "Customer Training", "description": "Explain system operation and maintenance to customer", "order": 10, "requires_photo": false, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- Solar Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('solar', 'Solar Panel Installation Checklist', 'Complete solar panel installation workflow',
'[
  {"title": "Roof Inspection", "description": "Verify roof condition and structural integrity", "order": 1, "requires_photo": true, "requires_verification": true},
  {"title": "Layout Planning", "description": "Mark panel placement and mounting locations", "order": 2, "requires_photo": true, "requires_verification": false},
  {"title": "Install Mounting Rails", "description": "Attach mounting rails and flashing to roof", "order": 3, "requires_photo": true, "requires_verification": true},
  {"title": "Panel Installation", "description": "Mount solar panels to racking system", "order": 4, "requires_photo": true, "requires_verification": false},
  {"title": "Electrical Wiring", "description": "Wire panels in series/parallel configuration", "order": 5, "requires_photo": true, "requires_verification": true},
  {"title": "Install Inverter", "description": "Mount and wire inverter system", "order": 6, "requires_photo": true, "requires_verification": true},
  {"title": "Install Monitoring System", "description": "Set up production monitoring equipment", "order": 7, "requires_photo": true, "requires_verification": false},
  {"title": "System Testing", "description": "Test all electrical connections and system output", "order": 8, "requires_photo": false, "requires_verification": true},
  {"title": "Inspection Approval", "description": "Pass local electrical and building inspections", "order": 9, "requires_photo": true, "requires_verification": true},
  {"title": "System Activation", "description": "Activate system and verify production", "order": 10, "requires_photo": false, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- Landscaping Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('landscaping', 'Landscape Installation Checklist', 'Full service landscaping project checklist',
'[
  {"title": "Site Survey", "description": "Document existing conditions and measurements", "order": 1, "requires_photo": true, "requires_verification": false},
  {"title": "Site Preparation", "description": "Clear vegetation and grade soil as needed", "order": 2, "requires_photo": true, "requires_verification": false},
  {"title": "Install Irrigation System", "description": "Lay irrigation lines and install sprinkler heads", "order": 3, "requires_photo": true, "requires_verification": true},
  {"title": "Soil Amendment", "description": "Add compost, fertilizer, or soil conditioners", "order": 4, "requires_photo": true, "requires_verification": false},
  {"title": "Hardscape Installation", "description": "Install pavers, retaining walls, or decorative elements", "order": 5, "requires_photo": true, "requires_verification": false},
  {"title": "Plant Installation", "description": "Plant trees, shrubs, and perennials according to plan", "order": 6, "requires_photo": true, "requires_verification": false},
  {"title": "Mulch Application", "description": "Apply mulch to beds and around plantings", "order": 7, "requires_photo": true, "requires_verification": false},
  {"title": "Sod or Seed Installation", "description": "Install sod or seed lawn areas", "order": 8, "requires_photo": true, "requires_verification": false},
  {"title": "Irrigation Testing", "description": "Test and adjust irrigation system", "order": 9, "requires_photo": false, "requires_verification": true},
  {"title": "Final Cleanup", "description": "Remove debris and conduct client walkthrough", "order": 10, "requires_photo": true, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- General Contracting Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('general_contracting', 'General Construction Checklist', 'Standard construction project checklist',
'[
  {"title": "Site Preparation", "description": "Clear and level construction area", "order": 1, "requires_photo": true, "requires_verification": false},
  {"title": "Foundation Work", "description": "Pour and cure foundation", "order": 2, "requires_photo": true, "requires_verification": true},
  {"title": "Framing", "description": "Complete structural framing", "order": 3, "requires_photo": true, "requires_verification": true},
  {"title": "Rough-In Plumbing", "description": "Install plumbing lines and fixtures", "order": 4, "requires_photo": true, "requires_verification": true},
  {"title": "Rough-In Electrical", "description": "Install electrical wiring and boxes", "order": 5, "requires_photo": true, "requires_verification": true},
  {"title": "Insulation", "description": "Install wall and ceiling insulation", "order": 6, "requires_photo": true, "requires_verification": true},
  {"title": "Drywall", "description": "Hang, tape, and finish drywall", "order": 7, "requires_photo": true, "requires_verification": false},
  {"title": "Interior Finishes", "description": "Install flooring, trim, and fixtures", "order": 8, "requires_photo": true, "requires_verification": false},
  {"title": "Exterior Finishes", "description": "Complete siding, roofing, and landscaping", "order": 9, "requires_photo": true, "requires_verification": false},
  {"title": "Final Inspection", "description": "Pass all building inspections", "order": 10, "requires_photo": true, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- Distribution Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('distribution', 'Material Distribution Checklist', 'Material delivery and distribution checklist',
'[
  {"title": "Order Verification", "description": "Verify order details and delivery address", "order": 1, "requires_photo": false, "requires_verification": true},
  {"title": "Load Inspection", "description": "Inspect materials for damage before loading", "order": 2, "requires_photo": true, "requires_verification": false},
  {"title": "Loading Process", "description": "Load materials safely and securely", "order": 3, "requires_photo": true, "requires_verification": false},
  {"title": "Route Planning", "description": "Plan optimal delivery route", "order": 4, "requires_photo": false, "requires_verification": false},
  {"title": "Site Access Check", "description": "Verify delivery site accessibility", "order": 5, "requires_photo": true, "requires_verification": false},
  {"title": "Unloading", "description": "Unload materials at designated location", "order": 6, "requires_photo": true, "requires_verification": true},
  {"title": "Material Inspection", "description": "Customer inspection of delivered materials", "order": 7, "requires_photo": true, "requires_verification": true},
  {"title": "Documentation", "description": "Obtain delivery signature and photos", "order": 8, "requires_photo": true, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- Electrical Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('electrical', 'Electrical Installation Checklist', 'Standard electrical installation workflow',
'[
  {"title": "Site Assessment", "description": "Assess electrical needs and plan layout", "order": 1, "requires_photo": true, "requires_verification": false},
  {"title": "Panel Installation", "description": "Install or upgrade electrical panel", "order": 2, "requires_photo": true, "requires_verification": true},
  {"title": "Conduit Installation", "description": "Install conduit and junction boxes", "order": 3, "requires_photo": true, "requires_verification": false},
  {"title": "Wire Pulling", "description": "Pull wires through conduit and boxes", "order": 4, "requires_photo": true, "requires_verification": false},
  {"title": "Device Installation", "description": "Install outlets, switches, and fixtures", "order": 5, "requires_photo": true, "requires_verification": false},
  {"title": "Circuit Testing", "description": "Test all circuits for proper operation", "order": 6, "requires_photo": false, "requires_verification": true},
  {"title": "Safety Inspection", "description": "Verify all safety requirements met", "order": 7, "requires_photo": true, "requires_verification": true},
  {"title": "Code Inspection", "description": "Pass electrical code inspection", "order": 8, "requires_photo": true, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- Exteriors Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('exteriors', 'Exterior Renovation Checklist', 'Complete exterior renovation workflow',
'[
  {"title": "Initial Assessment", "description": "Document current exterior condition", "order": 1, "requires_photo": true, "requires_verification": false},
  {"title": "Surface Preparation", "description": "Clean and prep surfaces for new materials", "order": 2, "requires_photo": true, "requires_verification": false},
  {"title": "Remove Old Materials", "description": "Remove old siding, trim, or finishes", "order": 3, "requires_photo": true, "requires_verification": false},
  {"title": "Repair Substrate", "description": "Repair any damaged sheathing or framing", "order": 4, "requires_photo": true, "requires_verification": true},
  {"title": "Install Weather Barrier", "description": "Install house wrap or weather barrier", "order": 5, "requires_photo": true, "requires_verification": false},
  {"title": "Install Siding", "description": "Install new siding materials", "order": 6, "requires_photo": true, "requires_verification": false},
  {"title": "Install Trim", "description": "Install corner boards, fascia, and trim", "order": 7, "requires_photo": true, "requires_verification": false},
  {"title": "Caulking and Sealing", "description": "Seal all joints and penetrations", "order": 8, "requires_photo": true, "requires_verification": false},
  {"title": "Final Inspection", "description": "Conduct final quality inspection", "order": 9, "requires_photo": true, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- Fencing Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('fencing', 'Fence Installation Checklist', 'Standard fence installation process',
'[
  {"title": "Property Survey", "description": "Verify property lines and mark fence location", "order": 1, "requires_photo": true, "requires_verification": true},
  {"title": "Utility Locating", "description": "Call 811 and verify utility locations", "order": 2, "requires_photo": true, "requires_verification": true},
  {"title": "Post Hole Digging", "description": "Dig post holes to proper depth", "order": 3, "requires_photo": true, "requires_verification": false},
  {"title": "Set Posts", "description": "Set posts in concrete and ensure plumb", "order": 4, "requires_photo": true, "requires_verification": true},
  {"title": "Install Rails", "description": "Attach horizontal rails between posts", "order": 5, "requires_photo": true, "requires_verification": false},
  {"title": "Install Fence Boards", "description": "Attach fence boards or panels", "order": 6, "requires_photo": true, "requires_verification": false},
  {"title": "Install Gates", "description": "Hang and adjust gates", "order": 7, "requires_photo": true, "requires_verification": true},
  {"title": "Final Touches", "description": "Install caps, stain, or paint as specified", "order": 8, "requires_photo": true, "requires_verification": false},
  {"title": "Cleanup", "description": "Remove all debris and excess materials", "order": 9, "requires_photo": true, "requires_verification": false}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- Flooring Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('flooring', 'Flooring Installation Checklist', 'Professional flooring installation process',
'[
  {"title": "Floor Assessment", "description": "Inspect and measure existing floor", "order": 1, "requires_photo": true, "requires_verification": false},
  {"title": "Remove Old Flooring", "description": "Remove existing flooring materials", "order": 2, "requires_photo": true, "requires_verification": false},
  {"title": "Subfloor Preparation", "description": "Repair and level subfloor", "order": 3, "requires_photo": true, "requires_verification": true},
  {"title": "Moisture Testing", "description": "Test subfloor moisture levels", "order": 4, "requires_photo": false, "requires_verification": true},
  {"title": "Install Underlayment", "description": "Install vapor barrier and underlayment", "order": 5, "requires_photo": true, "requires_verification": false},
  {"title": "Acclimate Materials", "description": "Allow flooring materials to acclimate", "order": 6, "requires_photo": true, "requires_verification": false},
  {"title": "Install Flooring", "description": "Install new flooring materials", "order": 7, "requires_photo": true, "requires_verification": false},
  {"title": "Install Transitions", "description": "Install transition strips and thresholds", "order": 8, "requires_photo": true, "requires_verification": false},
  {"title": "Install Baseboards", "description": "Install or reinstall baseboards", "order": 9, "requires_photo": true, "requires_verification": false},
  {"title": "Final Cleanup", "description": "Clean floor and conduct walkthrough", "order": 10, "requires_photo": true, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- Painting Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('painting', 'Professional Painting Checklist', 'Interior and exterior painting workflow',
'[
  {"title": "Surface Assessment", "description": "Inspect surfaces and identify repairs needed", "order": 1, "requires_photo": true, "requires_verification": false},
  {"title": "Surface Preparation", "description": "Clean, sand, and repair surfaces", "order": 2, "requires_photo": true, "requires_verification": false},
  {"title": "Masking and Protection", "description": "Mask trim and protect floors/furniture", "order": 3, "requires_photo": true, "requires_verification": false},
  {"title": "Prime Surfaces", "description": "Apply primer to prepared surfaces", "order": 4, "requires_photo": true, "requires_verification": false},
  {"title": "First Coat", "description": "Apply first coat of paint", "order": 5, "requires_photo": true, "requires_verification": false},
  {"title": "Second Coat", "description": "Apply second coat of paint", "order": 6, "requires_photo": true, "requires_verification": false},
  {"title": "Detail Work", "description": "Complete trim and detail painting", "order": 7, "requires_photo": true, "requires_verification": false},
  {"title": "Touch-ups", "description": "Perform any necessary touch-ups", "order": 8, "requires_photo": true, "requires_verification": false},
  {"title": "Cleanup", "description": "Remove masking and clean area", "order": 9, "requires_photo": true, "requires_verification": false},
  {"title": "Final Inspection", "description": "Conduct quality check with client", "order": 10, "requires_photo": true, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- Plumbing Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('plumbing', 'Plumbing Installation Checklist', 'Complete plumbing installation process',
'[
  {"title": "Site Assessment", "description": "Assess plumbing needs and plan layout", "order": 1, "requires_photo": true, "requires_verification": false},
  {"title": "Rough-In Installation", "description": "Install supply and drain lines", "order": 2, "requires_photo": true, "requires_verification": true},
  {"title": "Pressure Testing", "description": "Test water lines for leaks", "order": 3, "requires_photo": true, "requires_verification": true},
  {"title": "Install Fixtures", "description": "Install sinks, toilets, and other fixtures", "order": 4, "requires_photo": true, "requires_verification": false},
  {"title": "Install Water Heater", "description": "Install or connect water heating system", "order": 5, "requires_photo": true, "requires_verification": true},
  {"title": "Gas Line Installation", "description": "Install gas lines if applicable", "order": 6, "requires_photo": true, "requires_verification": true},
  {"title": "Final Connections", "description": "Make all final plumbing connections", "order": 7, "requires_photo": true, "requires_verification": false},
  {"title": "System Testing", "description": "Test all fixtures and drains", "order": 8, "requires_photo": false, "requires_verification": true},
  {"title": "Code Inspection", "description": "Pass plumbing code inspection", "order": 9, "requires_photo": true, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- Pool Building Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('pool_building', 'Pool Construction Checklist', 'Complete swimming pool construction workflow',
'[
  {"title": "Site Layout", "description": "Mark pool location and verify measurements", "order": 1, "requires_photo": true, "requires_verification": true},
  {"title": "Excavation", "description": "Dig pool hole to specifications", "order": 2, "requires_photo": true, "requires_verification": false},
  {"title": "Plumbing Installation", "description": "Install pool plumbing and drains", "order": 3, "requires_photo": true, "requires_verification": true},
  {"title": "Steel Installation", "description": "Install rebar reinforcement", "order": 4, "requires_photo": true, "requires_verification": true},
  {"title": "Shotcrete/Gunite", "description": "Spray concrete shell", "order": 5, "requires_photo": true, "requires_verification": true},
  {"title": "Tile Installation", "description": "Install waterline tile", "order": 6, "requires_photo": true, "requires_verification": false},
  {"title": "Coping Installation", "description": "Install pool coping", "order": 7, "requires_photo": true, "requires_verification": false},
  {"title": "Deck Installation", "description": "Pour or install pool deck", "order": 8, "requires_photo": true, "requires_verification": false},
  {"title": "Equipment Installation", "description": "Install pump, filter, and heater", "order": 9, "requires_photo": true, "requires_verification": true},
  {"title": "Plaster/Finish", "description": "Apply pool finish", "order": 10, "requires_photo": true, "requires_verification": true},
  {"title": "Fill and Start-Up", "description": "Fill pool and balance chemistry", "order": 11, "requires_photo": true, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- Property Management Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('property_management', 'Property Inspection Checklist', 'Comprehensive property inspection workflow',
'[
  {"title": "Exterior Inspection", "description": "Inspect building exterior, roof, and grounds", "order": 1, "requires_photo": true, "requires_verification": false},
  {"title": "Common Areas", "description": "Inspect lobbies, hallways, and shared spaces", "order": 2, "requires_photo": true, "requires_verification": false},
  {"title": "Unit Inspection", "description": "Inspect individual units for damage or issues", "order": 3, "requires_photo": true, "requires_verification": false},
  {"title": "HVAC Systems", "description": "Check heating and cooling systems", "order": 4, "requires_photo": true, "requires_verification": true},
  {"title": "Plumbing Check", "description": "Inspect plumbing fixtures and check for leaks", "order": 5, "requires_photo": true, "requires_verification": false},
  {"title": "Electrical Systems", "description": "Test electrical outlets and lighting", "order": 6, "requires_photo": true, "requires_verification": true},
  {"title": "Safety Systems", "description": "Test smoke detectors and security systems", "order": 7, "requires_photo": false, "requires_verification": true},
  {"title": "Document Issues", "description": "Compile list of needed repairs and maintenance", "order": 8, "requires_photo": true, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- Security Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('security', 'Security System Installation Checklist', 'Security system installation process',
'[
  {"title": "Site Survey", "description": "Assess property and identify security needs", "order": 1, "requires_photo": true, "requires_verification": false},
  {"title": "Camera Placement", "description": "Mark camera locations for optimal coverage", "order": 2, "requires_photo": true, "requires_verification": true},
  {"title": "Install Control Panel", "description": "Mount and wire control panel", "order": 3, "requires_photo": true, "requires_verification": true},
  {"title": "Install Cameras", "description": "Mount and wire security cameras", "order": 4, "requires_photo": true, "requires_verification": false},
  {"title": "Install Door Sensors", "description": "Install door and window sensors", "order": 5, "requires_photo": true, "requires_verification": false},
  {"title": "Install Motion Detectors", "description": "Mount motion sensors in key areas", "order": 6, "requires_photo": true, "requires_verification": false},
  {"title": "Network Configuration", "description": "Configure network and remote access", "order": 7, "requires_photo": false, "requires_verification": true},
  {"title": "System Testing", "description": "Test all sensors and cameras", "order": 8, "requires_photo": false, "requires_verification": true},
  {"title": "Customer Training", "description": "Train customer on system operation", "order": 9, "requires_photo": false, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- Sign Installation Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('sign_installation', 'Sign Installation Checklist', 'Commercial sign installation workflow',
'[
  {"title": "Site Survey", "description": "Survey installation location and measure", "order": 1, "requires_photo": true, "requires_verification": false},
  {"title": "Permit Verification", "description": "Verify all permits are approved", "order": 2, "requires_photo": true, "requires_verification": true},
  {"title": "Foundation Preparation", "description": "Prepare foundation or mounting surface", "order": 3, "requires_photo": true, "requires_verification": false},
  {"title": "Structure Installation", "description": "Install sign structure or cabinet", "order": 4, "requires_photo": true, "requires_verification": true},
  {"title": "Electrical Installation", "description": "Wire sign for illumination", "order": 5, "requires_photo": true, "requires_verification": true},
  {"title": "Face Installation", "description": "Install sign faces or graphics", "order": 6, "requires_photo": true, "requires_verification": false},
  {"title": "Lighting Test", "description": "Test all lighting components", "order": 7, "requires_photo": true, "requires_verification": true},
  {"title": "Final Inspection", "description": "Conduct final inspection and photos", "order": 8, "requires_photo": true, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- Stone Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('stone', 'Stone Installation Checklist', 'Natural stone and masonry installation',
'[
  {"title": "Surface Preparation", "description": "Prepare and level installation surface", "order": 1, "requires_photo": true, "requires_verification": false},
  {"title": "Layout Planning", "description": "Dry lay stones and plan pattern", "order": 2, "requires_photo": true, "requires_verification": false},
  {"title": "Mortar Preparation", "description": "Mix mortar or thin-set to proper consistency", "order": 3, "requires_photo": false, "requires_verification": false},
  {"title": "Stone Installation", "description": "Set stones in mortar bed", "order": 4, "requires_photo": true, "requires_verification": false},
  {"title": "Leveling and Spacing", "description": "Ensure proper spacing and level", "order": 5, "requires_photo": true, "requires_verification": true},
  {"title": "Grouting", "description": "Apply grout between stones", "order": 6, "requires_photo": true, "requires_verification": false},
  {"title": "Cleaning", "description": "Clean excess mortar and grout", "order": 7, "requires_photo": true, "requires_verification": false},
  {"title": "Sealing", "description": "Apply sealer to stone surface", "order": 8, "requires_photo": true, "requires_verification": false},
  {"title": "Final Inspection", "description": "Inspect quality and conduct walkthrough", "order": 9, "requires_photo": true, "requires_verification": true}
]'::jsonb);

-- ----------------------------------------------------------------------------
-- Windows & Doors Industry Template
-- ----------------------------------------------------------------------------
INSERT INTO industry_templates (industry, name, description, template_data) VALUES
('windows_doors', 'Window and Door Installation Checklist', 'Professional window and door installation',
'[
  {"title": "Opening Measurement", "description": "Measure rough openings accurately", "order": 1, "requires_photo": true, "requires_verification": true},
  {"title": "Remove Old Units", "description": "Carefully remove existing windows/doors", "order": 2, "requires_photo": true, "requires_verification": false},
  {"title": "Opening Preparation", "description": "Clean and repair rough opening", "order": 3, "requires_photo": true, "requires_verification": false},
  {"title": "Flashing Installation", "description": "Install sill pan and perimeter flashing", "order": 4, "requires_photo": true, "requires_verification": true},
  {"title": "Unit Installation", "description": "Set and level new window/door unit", "order": 5, "requires_photo": true, "requires_verification": true},
  {"title": "Shimming and Squaring", "description": "Shim unit square and plumb", "order": 6, "requires_photo": true, "requires_verification": true},
  {"title": "Fastening", "description": "Secure unit to opening", "order": 7, "requires_photo": true, "requires_verification": false},
  {"title": "Insulation", "description": "Insulate around unit perimeter", "order": 8, "requires_photo": true, "requires_verification": false},
  {"title": "Exterior Trim", "description": "Install exterior trim and casing", "order": 9, "requires_photo": true, "requires_verification": false},
  {"title": "Interior Trim", "description": "Install interior trim and casing", "order": 10, "requires_photo": true, "requires_verification": false},
  {"title": "Sealing", "description": "Caulk all joints and seams", "order": 11, "requires_photo": true, "requires_verification": false},
  {"title": "Operation Test", "description": "Test window/door operation and locks", "order": 12, "requires_photo": false, "requires_verification": true}
]'::jsonb);

-- ============================================================================
-- END OF INDUSTRY TEMPLATES SEED DATA
-- ============================================================================
