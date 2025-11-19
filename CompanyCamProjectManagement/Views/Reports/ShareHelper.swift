//
//  ShareHelper.swift
//  CompanyCamProjectManagement
//
//  Helper utilities for sharing reports via iOS share sheet
//

import SwiftUI
import UIKit

// MARK: - Activity View Controller for SwiftUI
struct ActivityViewController: UIViewControllerRepresentable {
    let activityItems: [Any]
    let applicationActivities: [UIActivity]?

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(
            activityItems: activityItems,
            applicationActivities: applicationActivities
        )
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
        // No updates needed
    }
}

// MARK: - View Extension for Easy Sharing
extension View {
    func shareSheet(isPresented: Binding<Bool>, items: [Any]) -> some View {
        self.sheet(isPresented: isPresented) {
            ActivityViewController(activityItems: items, applicationActivities: nil)
        }
    }
}

// MARK: - Report Text Generator
struct ReportTextGenerator {

    static func generateInsuranceReportText(
        reportType: ReportType,
        project: Project,
        selectedPhotos: [UUID],
        description: String,
        estimatedCost: Double
    ) -> String {
        var text = """
        \(reportType.title)
        Generated: \(Date().formatted(date: .long, time: .shortened))

        PROJECT DETAILS
        ---------------
        Project Name: \(project.name)
        Client: \(project.clientName.isEmpty ? "Not specified" : project.clientName)
        Address: \(project.address.isEmpty ? "Not specified" : project.address)
        Industry: \(project.industry)
        Date: \(project.createdDate.formatted(date: .long, time: .omitted))

        DOCUMENTATION
        -------------
        Number of Photos: \(selectedPhotos.count)

        DESCRIPTION
        -----------
        \(description)

        """

        if estimatedCost > 0 {
            text += """

            ESTIMATED COST
            --------------
            $\(Int(estimatedCost))

            """
        }

        text += """

        ---
        Generated with CompanyCam Project Management
        """

        return text
    }

    static func generateDeliveryReportText(
        project: Project,
        materialType: String,
        supplierName: String,
        poNumber: String,
        expectedQuantity: String,
        actualQuantity: String,
        deliveryDate: Date,
        status: DeliveryStatus,
        notes: String
    ) -> String {
        var text = """
        Delivery Confirmation Report
        Generated: \(Date().formatted(date: .long, time: .shortened))

        PROJECT DETAILS
        ---------------
        Project Name: \(project.name)
        Client: \(project.clientName.isEmpty ? "Not specified" : project.clientName)
        Address: \(project.address.isEmpty ? "Not specified" : project.address)
        Industry: \(project.industry)

        DELIVERY DETAILS
        ----------------
        Material Type: \(materialType)
        Supplier: \(supplierName)
        PO Number: \(poNumber.isEmpty ? "Not specified" : poNumber)
        Delivery Date: \(deliveryDate.formatted(date: .long, time: .omitted))
        Expected Quantity: \(expectedQuantity.isEmpty ? "Not specified" : expectedQuantity)
        Actual Quantity: \(actualQuantity.isEmpty ? "Not specified" : actualQuantity)
        Status: \(status.rawValue)

        """

        if !notes.isEmpty {
            text += """

            DELIVERY NOTES
            --------------
            \(notes)

            """
        }

        text += """

        ---
        Generated with CompanyCam Project Management
        """

        return text
    }

    static func generateMaterialEstimationText(
        project: Project,
        materialCategory: String,
        measurementUnit: String,
        estimatedArea: Double,
        wasteFactor: Double,
        notes: String
    ) -> String {
        let totalWithWaste = estimatedArea * (1 + wasteFactor / 100)

        var text = """
        Material Estimation Report
        Generated: \(Date().formatted(date: .long, time: .shortened))

        PROJECT DETAILS
        ---------------
        Project Name: \(project.name)
        Client: \(project.clientName.isEmpty ? "Not specified" : project.clientName)
        Address: \(project.address.isEmpty ? "Not specified" : project.address)
        Industry: \(project.industry)

        ESTIMATION DETAILS
        ------------------
        Material Category: \(materialCategory)
        Measurement Unit: \(measurementUnit)
        Base Quantity: \(String(format: "%.2f", estimatedArea)) \(measurementUnit)
        Waste Factor: \(Int(wasteFactor))%
        Total Required: \(String(format: "%.2f", totalWithWaste)) \(measurementUnit)

        """

        if !notes.isEmpty {
            text += """

            ADDITIONAL NOTES
            ----------------
            \(notes)

            """
        }

        text += """

        DISCLAIMER
        ----------
        This estimate is based on AI analysis and photo measurements. Actual material
        requirements may vary based on site conditions, installation method, and other
        factors. Professional verification is recommended.

        ---
        Generated with CompanyCam Project Management
        """

        return text
    }

    static func generateProjectSummaryText(
        project: Project,
        dateRange: DateRange,
        includePhotos: Bool,
        includeChecklists: Bool,
        includeFinancials: Bool
    ) -> String {
        var text = """
        Project Summary Report
        Generated: \(Date().formatted(date: .long, time: .shortened))
        Period: \(dateRange.rawValue)

        PROJECT DETAILS
        ---------------
        Project Name: \(project.name)
        Client: \(project.clientName.isEmpty ? "Not specified" : project.clientName)
        Address: \(project.address.isEmpty ? "Not specified" : project.address)
        Industry: \(project.industry)
        Created Date: \(project.createdDate.formatted(date: .long, time: .omitted))
        Overall Progress: \(Int(project.progressPercentage))%
        Status: \(project.status.rawValue)

        PROGRESS OVERVIEW
        -----------------
        Overall Completion: \(Int(project.progressPercentage))%
        Total Photos: \(project.photos.count)
        Total Checklists: \(project.checklists.count)
        Total Tasks: \(project.checklists.reduce(0) { $0 + $1.totalItems })

        """

        if includeChecklists && !project.checklists.isEmpty {
            text += """

            CHECKLIST STATUS
            ----------------
            """
            for checklist in project.checklists {
                text += """

                \(checklist.title): \(Int(checklist.progressPercentage))%
                  - \(checklist.completedItems) of \(checklist.totalItems) tasks completed
                """
                if checklist.isArchived {
                    text += " (Archived)"
                }
            }
            text += "\n"
        }

        if includePhotos {
            text += """

            PHOTO DOCUMENTATION
            -------------------
            Total Photos: \(project.photos.count)
            """
            let damagePhotos = project.photos.filter { $0.damageDetected }
            if !damagePhotos.isEmpty {
                text += "\nPhotos with Damage Detected: \(damagePhotos.count)"
            }
            text += "\n"
        }

        if includeFinancials {
            let duration = Calendar.current.dateComponents([.day], from: project.createdDate, to: Date()).day ?? 0
            text += """

            FINANCIAL SUMMARY
            -----------------
            Estimated Value: $\(Int(project.estimatedValue))
            Project Duration: \(duration) days

            """
        }

        if !project.descriptionText.isEmpty {
            text += """

            PROJECT DESCRIPTION
            -------------------
            \(project.descriptionText)

            """
        }

        text += """

        ---
        Generated with CompanyCam Project Management
        """

        return text
    }

    static func generateRoofingInspectionText(
        project: Project,
        inspectionDate: Date,
        roofType: String,
        roofAge: String,
        condition: String,
        urgency: String,
        damageNotes: String,
        recommendations: String,
        estimatedCost: Double
    ) -> String {
        var text = """
        Roofing Inspection Report
        Professional Assessment

        Inspection Date: \(inspectionDate.formatted(date: .long, time: .omitted))
        Priority: \(urgency)

        PROPERTY DETAILS
        ----------------
        Project Name: \(project.name)
        Property Owner: \(project.clientName.isEmpty ? "Not specified" : project.clientName)
        Address: \(project.address.isEmpty ? "Not specified" : project.address)

        ROOF SPECIFICATIONS
        -------------------
        Roof Type: \(roofType)
        Estimated Age: \(roofAge.isEmpty ? "Unknown" : roofAge + " years")
        Overall Condition: \(condition)
        Repair Urgency: \(urgency)

        """

        if !damageNotes.isEmpty {
            text += """

            DAMAGE ASSESSMENT
            -----------------
            \(damageNotes)

            """
        }

        if !recommendations.isEmpty {
            text += """

            REPAIR RECOMMENDATIONS
            ----------------------
            \(recommendations)

            """
        }

        if estimatedCost > 0 {
            text += """

            ESTIMATED REPAIR COST
            ---------------------
            $\(Int(estimatedCost))
            (Includes Labor & Materials)

            """
        }

        text += """

        IMPORTANT NOTICE
        ----------------
        This inspection report is based on visual assessment and AI-assisted damage
        detection. Costs are estimates only. A complete structural inspection may reveal
        additional issues. Contact a licensed roofing contractor for detailed quotes.

        ---
        Generated with CompanyCam Project Management
        """

        return text
    }

    static func generateHVACMaintenanceText(
        project: Project,
        maintenanceDate: Date,
        systemType: String,
        systemAge: String,
        maintenanceType: String,
        filterStatus: String,
        refrigerantLevel: String,
        systemPerformance: String,
        serviceNotes: String,
        nextServiceDate: Date
    ) -> String {
        var text = """
        HVAC Maintenance Report

        Service Date: \(maintenanceDate.formatted(date: .long, time: .omitted))
        Service Type: \(maintenanceType)

        PROPERTY DETAILS
        ----------------
        Project Name: \(project.name)
        Property Owner: \(project.clientName.isEmpty ? "Not specified" : project.clientName)
        Address: \(project.address.isEmpty ? "Not specified" : project.address)

        SYSTEM INFORMATION
        ------------------
        System Type: \(systemType)
        System Age: \(systemAge.isEmpty ? "Unknown" : systemAge + " years")
        Service Type: \(maintenanceType)
        Performance Rating: \(systemPerformance)

        SERVICE PERFORMED
        -----------------
        Air Filter: \(filterStatus)
        Refrigerant Level: \(refrigerantLevel)
        System Performance: \(systemPerformance)
        Electrical Connections: Inspected
        Thermostat Calibration: Verified
        Condensate Drain: Cleaned

        """

        if !serviceNotes.isEmpty {
            text += """

            TECHNICIAN NOTES
            ----------------
            \(serviceNotes)

            """
        }

        let daysUntilNext = Calendar.current.dateComponents([.day], from: Date(), to: nextServiceDate).day ?? 0
        text += """

        NEXT SCHEDULED SERVICE
        ----------------------
        Date: \(nextServiceDate.formatted(date: .long, time: .omitted))
        (\(daysUntilNext) days from today)

        MAINTENANCE RECOMMENDATIONS
        ----------------------------
        Regular maintenance helps ensure optimal system performance and extends equipment
        life. Schedule seasonal check-ups and replace filters every 3 months for best results.

        ---
        Generated with CompanyCam Project Management
        """

        return text
    }

    static func generateSolarInstallationText(
        project: Project,
        installationDate: Date,
        systemCapacity: String,
        numberOfPanels: String,
        panelManufacturer: String,
        inverterType: String,
        roofOrientation: String,
        estimatedAnnualProduction: String,
        warrantyYears: String,
        installationNotes: String
    ) -> String {
        var text = """
        Solar Installation Report
        System Commissioning & Documentation

        Installed: \(installationDate.formatted(date: .long, time: .omitted))

        PROPERTY DETAILS
        ----------------
        Project Name: \(project.name)
        Property Owner: \(project.clientName.isEmpty ? "Not specified" : project.clientName)
        Address: \(project.address.isEmpty ? "Not specified" : project.address)

        SYSTEM SPECIFICATIONS
        ---------------------
        System Capacity: \(systemCapacity) kW
        Number of Panels: \(numberOfPanels)
        Panel Manufacturer: \(panelManufacturer.isEmpty ? "Not specified" : panelManufacturer)
        Inverter Type: \(inverterType)
        Roof Orientation: \(roofOrientation)
        Warranty Period: \(warrantyYears) years

        """

        if let production = Double(estimatedAnnualProduction), production > 0 {
            text += """

            ENERGY PRODUCTION FORECAST
            --------------------------
            Daily Average: \(Int(production / 365)) kWh
            Monthly Average: \(Int(production / 12)) kWh
            Annual Total: \(Int(production)) kWh

            Estimated Annual Savings: $\(Int(production * 0.12))
            (Based on $0.12/kWh rate)

            """
        }

        if !installationNotes.isEmpty {
            text += """

            INSTALLATION NOTES
            ------------------
            \(installationNotes)

            """
        }

        text += """

        WARRANTY INFORMATION
        --------------------
        Product Warranty: \(warrantyYears) years on panels and equipment
        Installation Warranty: 10 years on workmanship
        Performance Guarantee: 80% output after 25 years

        SYSTEM MONITORING & MAINTENANCE
        --------------------------------
        Monitor your system's performance through the mobile app. Clean panels twice yearly
        for optimal performance. Contact us immediately if you notice a significant drop in
        production.

        ---
        Generated with CompanyCam Project Management
        """

        return text
    }
}
