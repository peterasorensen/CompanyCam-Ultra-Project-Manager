//
//  IndustryTemplates.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation

struct IndustryTemplates {
    static func getAllTemplates() -> [ChecklistTemplateDefinition] {
        return [
            // Roofing Templates
            roofingInstallationTemplate(),
            roofingInspectionTemplate(),

            // Restoration Templates
            restorationAssessmentTemplate(),
            restorationCompletionTemplate(),

            // HVAC Templates
            hvacInstallationTemplate(),
            hvacMaintenanceTemplate(),

            // Solar Templates
            solarInstallationTemplate(),
            solarInspectionTemplate(),

            // Landscaping Templates
            landscapingProjectTemplate(),

            // General Contracting Templates
            generalContractingTemplate(),

            // Additional Industry Templates
            electricalInstallationTemplate(),
            plumbingInstallationTemplate(),
            paintingProjectTemplate(),
            fencingInstallationTemplate()
        ]
    }

    // MARK: - Roofing Templates

    static func roofingInstallationTemplate() -> ChecklistTemplateDefinition {
        ChecklistTemplateDefinition(
            name: "Roofing Installation",
            description: "Complete checklist for residential/commercial roof installation",
            industry: Industry.roofing,
            category: .installation,
            items: [
                TemplateItemDefinition(
                    title: "Site Inspection and Preparation",
                    description: "Inspect site, check weather conditions, prepare work area",
                    order: 0,
                    isRequired: true,
                    estimatedDuration: 1800, // 30 minutes
                    keywords: ["inspection", "site prep", "preparation", "setup"]
                ),
                TemplateItemDefinition(
                    title: "Remove Old Roofing Material",
                    description: "Strip existing shingles, felt, and damaged decking",
                    order: 1,
                    isRequired: true,
                    estimatedDuration: 14400, // 4 hours
                    keywords: ["removal", "tear off", "strip", "demolition"]
                ),
                TemplateItemDefinition(
                    title: "Inspect and Repair Decking",
                    description: "Check for damaged plywood/OSB and replace as needed",
                    order: 2,
                    isRequired: true,
                    estimatedDuration: 7200, // 2 hours
                    keywords: ["decking", "plywood", "repair", "replace"]
                ),
                TemplateItemDefinition(
                    title: "Install Drip Edge",
                    description: "Install metal drip edge along eaves and rakes",
                    order: 3,
                    isRequired: true,
                    estimatedDuration: 3600, // 1 hour
                    keywords: ["drip edge", "metal edge", "eaves"]
                ),
                TemplateItemDefinition(
                    title: "Apply Underlayment",
                    description: "Install roofing felt or synthetic underlayment",
                    order: 4,
                    isRequired: true,
                    estimatedDuration: 5400, // 1.5 hours
                    keywords: ["underlayment", "felt", "ice and water shield"]
                ),
                TemplateItemDefinition(
                    title: "Install Starter Shingles",
                    description: "Apply starter strip along eaves",
                    order: 5,
                    isRequired: true,
                    estimatedDuration: 1800, // 30 minutes
                    keywords: ["starter", "starter strip", "first course"]
                ),
                TemplateItemDefinition(
                    title: "Install Field Shingles",
                    description: "Install main roofing shingles across entire roof",
                    order: 6,
                    isRequired: true,
                    estimatedDuration: 21600, // 6 hours
                    keywords: ["shingles", "field", "installation", "laying shingles"]
                ),
                TemplateItemDefinition(
                    title: "Install Ridge Cap",
                    description: "Install ridge cap shingles along all ridges and hips",
                    order: 7,
                    isRequired: true,
                    estimatedDuration: 3600, // 1 hour
                    keywords: ["ridge cap", "ridge", "hip", "peak"]
                ),
                TemplateItemDefinition(
                    title: "Install Flashing",
                    description: "Install flashing around chimneys, vents, and skylights",
                    order: 8,
                    isRequired: true,
                    estimatedDuration: 5400, // 1.5 hours
                    keywords: ["flashing", "chimney", "vent", "skylight"]
                ),
                TemplateItemDefinition(
                    title: "Final Inspection and Cleanup",
                    description: "Inspect completed work, cleanup debris, haul away materials",
                    order: 9,
                    isRequired: true,
                    estimatedDuration: 3600, // 1 hour
                    keywords: ["cleanup", "inspection", "final", "debris"]
                )
            ]
        )
    }

    static func roofingInspectionTemplate() -> ChecklistTemplateDefinition {
        ChecklistTemplateDefinition(
            name: "Roof Inspection",
            description: "Comprehensive roof condition assessment",
            industry: Industry.roofing,
            category: .inspection,
            items: [
                TemplateItemDefinition(title: "Exterior Inspection - Shingle Condition", description: "Check for missing, damaged, or curling shingles", order: 0, isRequired: true, estimatedDuration: 1800, keywords: ["shingles", "exterior", "damage"]),
                TemplateItemDefinition(title: "Check Flashing and Seals", description: "Inspect flashing around chimneys, vents, and valleys", order: 1, isRequired: true, estimatedDuration: 1200, keywords: ["flashing", "seals", "chimney"]),
                TemplateItemDefinition(title: "Gutter and Drainage Inspection", description: "Check gutters, downspouts, and drainage systems", order: 2, isRequired: true, estimatedDuration: 900, keywords: ["gutters", "drainage", "downspouts"]),
                TemplateItemDefinition(title: "Interior Inspection - Attic", description: "Check for water damage, insulation, and ventilation", order: 3, isRequired: true, estimatedDuration: 1800, keywords: ["attic", "interior", "water damage"]),
                TemplateItemDefinition(title: "Document Findings with Photos", description: "Take detailed photos of all issues and concerns", order: 4, isRequired: true, estimatedDuration: 1200, keywords: ["photos", "documentation", "evidence"])
            ]
        )
    }

    // MARK: - Restoration Templates

    static func restorationAssessmentTemplate() -> ChecklistTemplateDefinition {
        ChecklistTemplateDefinition(
            name: "Restoration Assessment",
            description: "Initial damage assessment for restoration projects",
            industry: Industry.restoration,
            category: .inspection,
            items: [
                TemplateItemDefinition(title: "Safety Assessment", description: "Evaluate structural safety and hazards", order: 0, isRequired: true, estimatedDuration: 1800, keywords: ["safety", "hazards", "structural"]),
                TemplateItemDefinition(title: "Water Damage Assessment", description: "Identify extent of water damage and moisture levels", order: 1, isRequired: true, estimatedDuration: 2400, keywords: ["water", "moisture", "damage"]),
                TemplateItemDefinition(title: "Mold Inspection", description: "Check for mold growth and contamination", order: 2, isRequired: true, estimatedDuration: 1800, keywords: ["mold", "contamination", "growth"]),
                TemplateItemDefinition(title: "Structural Damage Assessment", description: "Evaluate damage to walls, floors, and ceilings", order: 3, isRequired: true, estimatedDuration: 2400, keywords: ["structural", "walls", "floors", "ceilings"]),
                TemplateItemDefinition(title: "Document with Photos and Videos", description: "Comprehensive documentation of all damage", order: 4, isRequired: true, estimatedDuration: 1800, keywords: ["photos", "videos", "documentation"]),
                TemplateItemDefinition(title: "Estimate Scope of Work", description: "Determine restoration requirements and timeline", order: 5, isRequired: true, estimatedDuration: 3600, keywords: ["estimate", "scope", "timeline"])
            ]
        )
    }

    static func restorationCompletionTemplate() -> ChecklistTemplateDefinition {
        ChecklistTemplateDefinition(
            name: "Restoration Completion",
            description: "Final steps for completing restoration work",
            industry: Industry.restoration,
            category: .projectCloseout,
            items: [
                TemplateItemDefinition(title: "Final Moisture Readings", description: "Verify all areas are properly dried", order: 0, isRequired: true, estimatedDuration: 1200, keywords: ["moisture", "dry", "readings"]),
                TemplateItemDefinition(title: "Air Quality Testing", description: "Confirm air quality meets standards", order: 1, isRequired: true, estimatedDuration: 1800, keywords: ["air quality", "testing", "standards"]),
                TemplateItemDefinition(title: "Final Walkthrough with Customer", description: "Review completed work with property owner", order: 2, isRequired: true, estimatedDuration: 2400, keywords: ["walkthrough", "customer", "review"]),
                TemplateItemDefinition(title: "Before/After Documentation", description: "Compile before and after photos for insurance", order: 3, isRequired: true, estimatedDuration: 1800, keywords: ["before", "after", "photos", "insurance"]),
                TemplateItemDefinition(title: "Obtain Customer Sign-off", description: "Get completion certificate signed", order: 4, isRequired: true, estimatedDuration: 600, keywords: ["sign-off", "certificate", "approval"])
            ]
        )
    }

    // MARK: - HVAC Templates

    static func hvacInstallationTemplate() -> ChecklistTemplateDefinition {
        ChecklistTemplateDefinition(
            name: "HVAC Installation",
            description: "Complete HVAC system installation checklist",
            industry: Industry.hvac,
            category: .installation,
            items: [
                TemplateItemDefinition(title: "Site Preparation and Safety", description: "Prepare installation area and safety equipment", order: 0, isRequired: true, estimatedDuration: 1800, keywords: ["preparation", "safety", "site"]),
                TemplateItemDefinition(title: "Remove Old Equipment", description: "Safely disconnect and remove existing HVAC system", order: 1, isRequired: false, estimatedDuration: 5400, keywords: ["removal", "disconnect", "old equipment"]),
                TemplateItemDefinition(title: "Install Indoor Unit/Furnace", description: "Position and secure indoor air handler or furnace", order: 2, isRequired: true, estimatedDuration: 7200, keywords: ["indoor unit", "furnace", "air handler"]),
                TemplateItemDefinition(title: "Install Outdoor Condenser", description: "Set and level outdoor condenser unit", order: 3, isRequired: true, estimatedDuration: 5400, keywords: ["condenser", "outdoor unit", "AC unit"]),
                TemplateItemDefinition(title: "Install Refrigerant Lines", description: "Run and connect refrigerant lines between units", order: 4, isRequired: true, estimatedDuration: 7200, keywords: ["refrigerant", "lines", "copper lines"]),
                TemplateItemDefinition(title: "Install Ductwork", description: "Install or modify ductwork as needed", order: 5, isRequired: true, estimatedDuration: 14400, keywords: ["ductwork", "ducts", "vents"]),
                TemplateItemDefinition(title: "Electrical Connections", description: "Complete all electrical wiring and connections", order: 6, isRequired: true, estimatedDuration: 5400, keywords: ["electrical", "wiring", "connections"]),
                TemplateItemDefinition(title: "Install Thermostat", description: "Mount and program thermostat", order: 7, isRequired: true, estimatedDuration: 1800, keywords: ["thermostat", "program", "controls"]),
                TemplateItemDefinition(title: "System Testing and Startup", description: "Test system operation and adjust settings", order: 8, isRequired: true, estimatedDuration: 3600, keywords: ["testing", "startup", "commissioning"]),
                TemplateItemDefinition(title: "Customer Training", description: "Train customer on system operation and maintenance", order: 9, isRequired: true, estimatedDuration: 1800, keywords: ["training", "customer", "operation"])
            ]
        )
    }

    static func hvacMaintenanceTemplate() -> ChecklistTemplateDefinition {
        ChecklistTemplateDefinition(
            name: "HVAC Maintenance",
            description: "Routine HVAC system maintenance",
            industry: Industry.hvac,
            category: .maintenance,
            items: [
                TemplateItemDefinition(title: "Replace Air Filters", description: "Install new air filters", order: 0, isRequired: true, estimatedDuration: 600, keywords: ["filters", "replace", "air filter"]),
                TemplateItemDefinition(title: "Clean Condenser Coils", description: "Clean outdoor unit coils and fins", order: 1, isRequired: true, estimatedDuration: 1800, keywords: ["coils", "condenser", "clean"]),
                TemplateItemDefinition(title: "Check Refrigerant Levels", description: "Test refrigerant charge and adjust if needed", order: 2, isRequired: true, estimatedDuration: 1800, keywords: ["refrigerant", "charge", "freon"]),
                TemplateItemDefinition(title: "Inspect Electrical Components", description: "Check all electrical connections and components", order: 3, isRequired: true, estimatedDuration: 1800, keywords: ["electrical", "connections", "inspect"]),
                TemplateItemDefinition(title: "Lubricate Moving Parts", description: "Oil motors and moving components", order: 4, isRequired: true, estimatedDuration: 1200, keywords: ["lubricate", "oil", "motors"]),
                TemplateItemDefinition(title: "Test System Performance", description: "Run system and verify proper operation", order: 5, isRequired: true, estimatedDuration: 1800, keywords: ["test", "performance", "operation"])
            ]
        )
    }

    // MARK: - Solar Templates

    static func solarInstallationTemplate() -> ChecklistTemplateDefinition {
        ChecklistTemplateDefinition(
            name: "Solar Panel Installation",
            description: "Complete solar system installation",
            industry: Industry.solar,
            category: .installation,
            items: [
                TemplateItemDefinition(title: "Roof Assessment", description: "Verify roof structure and condition for solar", order: 0, isRequired: true, estimatedDuration: 3600, keywords: ["roof", "assessment", "structure"]),
                TemplateItemDefinition(title: "Install Mounting System", description: "Install rails and mounting hardware", order: 1, isRequired: true, estimatedDuration: 10800, keywords: ["mounting", "rails", "hardware"]),
                TemplateItemDefinition(title: "Install Solar Panels", description: "Mount and secure all solar panels", order: 2, isRequired: true, estimatedDuration: 14400, keywords: ["panels", "solar panels", "modules"]),
                TemplateItemDefinition(title: "Wire Panel Arrays", description: "Connect panels in series and parallel", order: 3, isRequired: true, estimatedDuration: 7200, keywords: ["wiring", "connections", "electrical"]),
                TemplateItemDefinition(title: "Install Inverter", description: "Mount and connect inverter system", order: 4, isRequired: true, estimatedDuration: 5400, keywords: ["inverter", "micro inverters", "power"]),
                TemplateItemDefinition(title: "Connect to Main Panel", description: "Integrate solar system with electrical panel", order: 5, isRequired: true, estimatedDuration: 5400, keywords: ["main panel", "electrical", "breaker"]),
                TemplateItemDefinition(title: "System Testing", description: "Test system output and verify operation", order: 6, isRequired: true, estimatedDuration: 3600, keywords: ["testing", "commissioning", "output"]),
                TemplateItemDefinition(title: "Monitoring System Setup", description: "Configure monitoring software and app", order: 7, isRequired: true, estimatedDuration: 1800, keywords: ["monitoring", "app", "software"])
            ]
        )
    }

    static func solarInspectionTemplate() -> ChecklistTemplateDefinition {
        ChecklistTemplateDefinition(
            name: "Solar System Inspection",
            description: "Routine solar system inspection",
            industry: Industry.solar,
            category: .inspection,
            items: [
                TemplateItemDefinition(title: "Visual Panel Inspection", description: "Check panels for damage or debris", order: 0, isRequired: true, estimatedDuration: 1800, keywords: ["panels", "visual", "damage"]),
                TemplateItemDefinition(title: "Check System Output", description: "Verify power generation meets expectations", order: 1, isRequired: true, estimatedDuration: 1200, keywords: ["output", "power", "generation"]),
                TemplateItemDefinition(title: "Inspect Mounting Hardware", description: "Check all mounts and connections are secure", order: 2, isRequired: true, estimatedDuration: 1800, keywords: ["mounting", "hardware", "secure"]),
                TemplateItemDefinition(title: "Test Inverter Operation", description: "Verify inverter is functioning properly", order: 3, isRequired: true, estimatedDuration: 1200, keywords: ["inverter", "operation", "test"]),
                TemplateItemDefinition(title: "Review Monitoring Data", description: "Check historical performance data", order: 4, isRequired: true, estimatedDuration: 900, keywords: ["monitoring", "data", "performance"])
            ]
        )
    }

    // MARK: - Landscaping Template

    static func landscapingProjectTemplate() -> ChecklistTemplateDefinition {
        ChecklistTemplateDefinition(
            name: "Landscaping Project",
            description: "Complete landscaping installation",
            industry: Industry.landscaping,
            category: .installation,
            items: [
                TemplateItemDefinition(title: "Site Survey and Preparation", description: "Survey site and prepare work area", order: 0, isRequired: true, estimatedDuration: 5400, keywords: ["survey", "preparation", "site"]),
                TemplateItemDefinition(title: "Grade and Level Terrain", description: "Establish proper drainage and grading", order: 1, isRequired: true, estimatedDuration: 14400, keywords: ["grading", "drainage", "level"]),
                TemplateItemDefinition(title: "Install Irrigation System", description: "Lay irrigation lines and install sprinklers", order: 2, isRequired: false, estimatedDuration: 21600, keywords: ["irrigation", "sprinklers", "water"]),
                TemplateItemDefinition(title: "Amend Soil", description: "Add topsoil and soil amendments", order: 3, isRequired: true, estimatedDuration: 7200, keywords: ["soil", "topsoil", "amendments"]),
                TemplateItemDefinition(title: "Install Plants and Trees", description: "Plant all vegetation per design", order: 4, isRequired: true, estimatedDuration: 18000, keywords: ["planting", "trees", "plants"]),
                TemplateItemDefinition(title: "Install Hardscaping", description: "Install pavers, retaining walls, or walkways", order: 5, isRequired: false, estimatedDuration: 28800, keywords: ["hardscape", "pavers", "walkway"]),
                TemplateItemDefinition(title: "Apply Mulch", description: "Spread mulch in all planted areas", order: 6, isRequired: true, estimatedDuration: 7200, keywords: ["mulch", "bark", "cover"]),
                TemplateItemDefinition(title: "Final Cleanup and Inspection", description: "Clean site and review completed work", order: 7, isRequired: true, estimatedDuration: 3600, keywords: ["cleanup", "final", "inspection"])
            ]
        )
    }

    // MARK: - General Contracting Template

    static func generalContractingTemplate() -> ChecklistTemplateDefinition {
        ChecklistTemplateDefinition(
            name: "General Construction Project",
            description: "Standard construction project checklist",
            industry: Industry.generalContracting,
            category: .projectSetup,
            items: [
                TemplateItemDefinition(title: "Obtain Permits", description: "Secure all required building permits", order: 0, isRequired: true, estimatedDuration: 0, keywords: ["permits", "approval", "city"]),
                TemplateItemDefinition(title: "Site Mobilization", description: "Set up job site and temporary facilities", order: 1, isRequired: true, estimatedDuration: 14400, keywords: ["mobilization", "setup", "site"]),
                TemplateItemDefinition(title: "Excavation and Foundation", description: "Complete foundation work", order: 2, isRequired: true, estimatedDuration: 0, keywords: ["excavation", "foundation", "concrete"]),
                TemplateItemDefinition(title: "Framing", description: "Complete structural framing", order: 3, isRequired: true, estimatedDuration: 0, keywords: ["framing", "walls", "structure"]),
                TemplateItemDefinition(title: "Rough-in MEP", description: "Install rough plumbing, electrical, and HVAC", order: 4, isRequired: true, estimatedDuration: 0, keywords: ["rough-in", "plumbing", "electrical"]),
                TemplateItemDefinition(title: "Insulation", description: "Install insulation throughout", order: 5, isRequired: true, estimatedDuration: 0, keywords: ["insulation", "thermal", "spray foam"]),
                TemplateItemDefinition(title: "Drywall", description: "Hang, tape, and finish drywall", order: 6, isRequired: true, estimatedDuration: 0, keywords: ["drywall", "sheetrock", "taping"]),
                TemplateItemDefinition(title: "Interior Finishes", description: "Complete flooring, painting, and trim", order: 7, isRequired: true, estimatedDuration: 0, keywords: ["finishes", "paint", "flooring", "trim"]),
                TemplateItemDefinition(title: "Final MEP", description: "Install fixtures and final connections", order: 8, isRequired: true, estimatedDuration: 0, keywords: ["fixtures", "final", "connections"]),
                TemplateItemDefinition(title: "Final Inspection", description: "Municipal inspection and certificate of occupancy", order: 9, isRequired: true, estimatedDuration: 0, keywords: ["inspection", "final", "occupancy"])
            ]
        )
    }

    // MARK: - Additional Industry Templates

    static func electricalInstallationTemplate() -> ChecklistTemplateDefinition {
        ChecklistTemplateDefinition(
            name: "Electrical Installation",
            description: "Electrical system installation",
            industry: .electrical,
            category: .installation,
            items: [
                TemplateItemDefinition(title: "Plan Review and Layout", description: "Review electrical plans and mark locations", order: 0, isRequired: true, estimatedDuration: 3600, keywords: ["plans", "layout", "review"]),
                TemplateItemDefinition(title: "Install Main Panel", description: "Mount and wire main electrical panel", order: 1, isRequired: true, estimatedDuration: 7200, keywords: ["panel", "main panel", "breaker box"]),
                TemplateItemDefinition(title: "Run Branch Circuits", description: "Install wiring for all circuits", order: 2, isRequired: true, estimatedDuration: 21600, keywords: ["wiring", "circuits", "romex"]),
                TemplateItemDefinition(title: "Install Outlets and Switches", description: "Install all receptacles and switches", order: 3, isRequired: true, estimatedDuration: 14400, keywords: ["outlets", "switches", "receptacles"]),
                TemplateItemDefinition(title: "Install Fixtures", description: "Install lighting fixtures", order: 4, isRequired: true, estimatedDuration: 7200, keywords: ["fixtures", "lights", "lighting"]),
                TemplateItemDefinition(title: "Testing and Commissioning", description: "Test all circuits and verify operation", order: 5, isRequired: true, estimatedDuration: 5400, keywords: ["testing", "commissioning", "verify"])
            ]
        )
    }

    static func plumbingInstallationTemplate() -> ChecklistTemplateDefinition {
        ChecklistTemplateDefinition(
            name: "Plumbing Installation",
            description: "Complete plumbing system installation",
            industry: .plumbing,
            category: .installation,
            items: [
                TemplateItemDefinition(title: "Underground Plumbing", description: "Install underground drain and water lines", order: 0, isRequired: true, estimatedDuration: 21600, keywords: ["underground", "drains", "sewer"]),
                TemplateItemDefinition(title: "Rough-in Water Supply", description: "Run water supply lines to all fixtures", order: 1, isRequired: true, estimatedDuration: 18000, keywords: ["water supply", "rough-in", "piping"]),
                TemplateItemDefinition(title: "Rough-in Drain Lines", description: "Install drain, waste, and vent piping", order: 2, isRequired: true, estimatedDuration: 18000, keywords: ["drains", "DWV", "waste", "vent"]),
                TemplateItemDefinition(title: "Pressure Test", description: "Test water lines for leaks", order: 3, isRequired: true, estimatedDuration: 3600, keywords: ["pressure test", "test", "leaks"]),
                TemplateItemDefinition(title: "Install Fixtures", description: "Install all plumbing fixtures", order: 4, isRequired: true, estimatedDuration: 14400, keywords: ["fixtures", "toilets", "sinks", "faucets"]),
                TemplateItemDefinition(title: "Final Inspection", description: "Test all fixtures and verify operation", order: 5, isRequired: true, estimatedDuration: 3600, keywords: ["inspection", "final", "test"])
            ]
        )
    }

    static func paintingProjectTemplate() -> ChecklistTemplateDefinition {
        ChecklistTemplateDefinition(
            name: "Painting Project",
            description: "Interior/exterior painting project",
            industry: .painting,
            category: .installation,
            items: [
                TemplateItemDefinition(title: "Surface Preparation", description: "Clean, scrape, and sand surfaces", order: 0, isRequired: true, estimatedDuration: 14400, keywords: ["prep", "sanding", "cleaning"]),
                TemplateItemDefinition(title: "Masking and Protection", description: "Mask trim and protect floors/furniture", order: 1, isRequired: true, estimatedDuration: 5400, keywords: ["masking", "tape", "protection"]),
                TemplateItemDefinition(title: "Prime Surfaces", description: "Apply primer to all surfaces", order: 2, isRequired: true, estimatedDuration: 10800, keywords: ["primer", "priming", "base coat"]),
                TemplateItemDefinition(title: "First Coat", description: "Apply first coat of paint", order: 3, isRequired: true, estimatedDuration: 14400, keywords: ["first coat", "painting", "coat"]),
                TemplateItemDefinition(title: "Second Coat", description: "Apply final coat of paint", order: 4, isRequired: true, estimatedDuration: 14400, keywords: ["second coat", "final coat", "finish"]),
                TemplateItemDefinition(title: "Touch-up and Cleanup", description: "Touch up any spots and remove masking", order: 5, isRequired: true, estimatedDuration: 5400, keywords: ["touch-up", "cleanup", "final"])
            ]
        )
    }

    static func fencingInstallationTemplate() -> ChecklistTemplateDefinition {
        ChecklistTemplateDefinition(
            name: "Fence Installation",
            description: "Fence installation project",
            industry: .fencing,
            category: .installation,
            items: [
                TemplateItemDefinition(title: "Site Survey and Layout", description: "Mark property lines and post locations", order: 0, isRequired: true, estimatedDuration: 3600, keywords: ["survey", "layout", "property line"]),
                TemplateItemDefinition(title: "Dig Post Holes", description: "Excavate holes for all fence posts", order: 1, isRequired: true, estimatedDuration: 7200, keywords: ["dig", "holes", "excavate", "auger"]),
                TemplateItemDefinition(title: "Set Posts", description: "Install and concrete all fence posts", order: 2, isRequired: true, estimatedDuration: 10800, keywords: ["posts", "concrete", "set posts"]),
                TemplateItemDefinition(title: "Install Rails", description: "Attach horizontal rails between posts", order: 3, isRequired: true, estimatedDuration: 7200, keywords: ["rails", "horizontal", "stringers"]),
                TemplateItemDefinition(title: "Install Pickets/Panels", description: "Install fence pickets or panels", order: 4, isRequired: true, estimatedDuration: 14400, keywords: ["pickets", "panels", "boards", "fence"]),
                TemplateItemDefinition(title: "Install Gates", description: "Hang and adjust gates", order: 5, isRequired: true, estimatedDuration: 5400, keywords: ["gates", "gate", "hinges"]),
                TemplateItemDefinition(title: "Final Inspection", description: "Check alignment and make final adjustments", order: 6, isRequired: true, estimatedDuration: 1800, keywords: ["inspection", "final", "adjustment"])
            ]
        )
    }
}

// MARK: - Supporting Types

struct ChecklistTemplateDefinition: Hashable {
    let name: String
    let description: String
    let industry: Industry
    let category: TemplateCategory
    let items: [TemplateItemDefinition]
}

struct TemplateItemDefinition: Hashable {
    let title: String
    let description: String
    let order: Int
    let isRequired: Bool
    let estimatedDuration: TimeInterval
    let keywords: [String]
}
