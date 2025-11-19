//
//  ReportPDFExporter.swift
//  CompanyCamProjectManagement
//
//  Helper extension for report PDF export functionality
//

import SwiftUI
import PDFKit

extension View {
    /// Exports the current view as a PDF and presents a share sheet
    /// - Parameters:
    ///   - fileName: The name for the PDF file
    ///   - completion: Optional completion handler with success status
    @MainActor
    func exportAsPDF(fileName: String, completion: ((Bool) -> Void)? = nil) {
        // Get the PDF data
        guard let pdfData = PDFService.generatePDF(from: self) else {
            completion?(false)
            return
        }

        // Present share sheet
        guard let viewController = getTopViewController() else {
            completion?(false)
            return
        }

        PDFService.sharePDF(pdfData, fileName: fileName, from: viewController)
        completion?(true)
    }
}

/// Struct to hold report preview view modifiers
struct ReportPDFExportModifier: ViewModifier {
    let reportName: String
    @Binding var isExporting: Bool

    func body(content: Content) -> some View {
        content
            .overlay(
                Group {
                    if isExporting {
                        ZStack {
                            Color.black.opacity(0.3)
                                .ignoresSafeArea()

                            VStack(spacing: 16) {
                                ProgressView()
                                    .scaleEffect(1.5)
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))

                                Text("Generating PDF...")
                                    .font(.headline)
                                    .foregroundColor(.white)
                            }
                            .padding(30)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color(.systemGray))
                            )
                        }
                    }
                }
            )
    }
}

extension View {
    /// Adds PDF export overlay when generating
    func withPDFExportOverlay(reportName: String, isExporting: Binding<Bool>) -> some View {
        modifier(ReportPDFExportModifier(reportName: reportName, isExporting: isExporting))
    }
}
