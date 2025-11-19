//
//  PDFService.swift
//  CompanyCamProjectManagement
//
//  PDF generation service for reports
//
//  This service provides reliable PDF generation from SwiftUI views by:
//  1. Adding views to window hierarchy for proper rendering (prevents black screen)
//  2. Using drawHierarchy instead of layer.render for better SwiftUI support
//  3. Setting white backgrounds explicitly at multiple levels
//  4. Supporting both single-page and multi-page documents
//

import SwiftUI
import PDFKit

class PDFService {

    // MARK: - PDF Generation

    /// Generates a PDF from a SwiftUI view
    /// - Parameters:
    ///   - view: The SwiftUI view to render
    ///   - pageSize: The page size for the PDF (default: US Letter)
    /// - Returns: PDF data or nil if generation fails
    @MainActor
    static func generatePDF<Content: View>(
        from view: Content,
        pageSize: CGSize = CGSize(width: 612, height: 792) // US Letter: 8.5" x 11" at 72 DPI
    ) -> Data? {
        // Wrap view with white background to prevent black screen
        let wrappedView = view
            .background(Color.white)
            .frame(width: pageSize.width, height: pageSize.height)

        // Create a hosting controller to render the SwiftUI view
        let hostingController = UIHostingController(rootView: wrappedView)

        // Critical: Set background color to prevent black screen
        hostingController.view.backgroundColor = .white

        // Size the view properly
        hostingController.view.frame = CGRect(origin: .zero, size: pageSize)

        // Add to a temporary window to ensure proper rendering
        // This is crucial for SwiftUI views to render correctly
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else {
            return nil
        }

        // Create a temporary container view
        let containerView = UIView(frame: CGRect(origin: .zero, size: pageSize))
        containerView.backgroundColor = .white
        containerView.addSubview(hostingController.view)

        // Add to window hierarchy temporarily (required for proper rendering)
        let tempView = UIView(frame: .zero)
        tempView.addSubview(containerView)
        window.addSubview(tempView)

        // Force layout
        hostingController.view.setNeedsLayout()
        hostingController.view.layoutIfNeeded()

        // Create PDF context
        let pdfMetaData = [
            kCGPDFContextCreator: "CompanyCam Project Management",
            kCGPDFContextAuthor: "CompanyCam",
            kCGPDFContextTitle: "Project Report"
        ]
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]

        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: pageSize), format: format)

        let data = renderer.pdfData { context in
            context.beginPage()

            // Fill white background first
            context.cgContext.setFillColor(UIColor.white.cgColor)
            context.cgContext.fill(CGRect(origin: .zero, size: pageSize))

            // Render the view
            hostingController.view.drawHierarchy(in: CGRect(origin: .zero, size: pageSize), afterScreenUpdates: true)
        }

        // Clean up - remove temporary view from hierarchy
        tempView.removeFromSuperview()

        return data
    }

    /// Generates a multi-page PDF from a SwiftUI view with dynamic content height
    /// - Parameters:
    ///   - view: The SwiftUI view to render
    ///   - pageWidth: The page width for the PDF (default: US Letter width)
    /// - Returns: PDF data or nil if generation fails
    @MainActor
    static func generateMultiPagePDF<Content: View>(
        from view: Content,
        pageWidth: CGFloat = 612
    ) -> Data? {
        // Wrap view with white background
        let wrappedView = view
            .background(Color.white)
            .frame(width: pageWidth)

        // Create a hosting controller to render the SwiftUI view
        let hostingController = UIHostingController(rootView: wrappedView)

        // Critical: Set background color to prevent black screen
        hostingController.view.backgroundColor = .white

        // Get window for temporary rendering
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else {
            return nil
        }

        // Calculate actual content height
        let targetSize = CGSize(width: pageWidth, height: UIView.layoutFittingCompressedSize.height)
        let contentSize = hostingController.view.systemLayoutSizeFitting(
            targetSize,
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )

        // Size the view
        hostingController.view.frame = CGRect(origin: .zero, size: contentSize)

        // Create a temporary container view
        let containerView = UIView(frame: CGRect(origin: .zero, size: contentSize))
        containerView.backgroundColor = .white
        containerView.addSubview(hostingController.view)

        // Add to window hierarchy temporarily (required for proper rendering)
        let tempView = UIView(frame: .zero)
        tempView.addSubview(containerView)
        window.addSubview(tempView)

        // Force layout
        hostingController.view.setNeedsLayout()
        hostingController.view.layoutIfNeeded()

        // Create PDF context
        let pdfMetaData = [
            kCGPDFContextCreator: "CompanyCam Project Management",
            kCGPDFContextAuthor: "CompanyCam",
            kCGPDFContextTitle: "Project Report"
        ]
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]

        // Calculate pages
        let pageHeight: CGFloat = 792 // US Letter height
        let numberOfPages = max(1, Int(ceil(contentSize.height / pageHeight)))

        let renderer = UIGraphicsPDFRenderer(
            bounds: CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight),
            format: format
        )

        let data = renderer.pdfData { context in
            for pageIndex in 0..<numberOfPages {
                context.beginPage()

                // Fill white background
                context.cgContext.setFillColor(UIColor.white.cgColor)
                context.cgContext.fill(CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight))

                // Save graphics state
                context.cgContext.saveGState()

                // Translate to render the correct portion of content
                let yOffset = CGFloat(pageIndex) * pageHeight
                context.cgContext.translateBy(x: 0, y: -yOffset)

                // Render the view
                hostingController.view.drawHierarchy(
                    in: CGRect(origin: .zero, size: contentSize),
                    afterScreenUpdates: true
                )

                // Restore graphics state
                context.cgContext.restoreGState()
            }
        }

        // Clean up - remove temporary view from hierarchy
        tempView.removeFromSuperview()

        return data
    }

    // MARK: - Sharing

    /// Presents a share sheet for the PDF
    /// - Parameters:
    ///   - pdfData: The PDF data to share
    ///   - fileName: The suggested file name
    ///   - sourceView: The source view for iPad popover presentation
    static func sharePDF(
        _ pdfData: Data,
        fileName: String,
        from viewController: UIViewController,
        sourceView: UIView? = nil
    ) {
        // Create temporary file
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("\(fileName).pdf")

        do {
            try pdfData.write(to: tempURL)

            // Present share sheet
            let activityViewController = UIActivityViewController(
                activityItems: [tempURL],
                applicationActivities: nil
            )

            // For iPad
            if let popover = activityViewController.popoverPresentationController {
                if let sourceView = sourceView {
                    popover.sourceView = sourceView
                    popover.sourceRect = sourceView.bounds
                } else {
                    popover.sourceView = viewController.view
                    popover.sourceRect = CGRect(x: viewController.view.bounds.midX,
                                               y: viewController.view.bounds.midY,
                                               width: 0,
                                               height: 0)
                    popover.permittedArrowDirections = []
                }
            }

            viewController.present(activityViewController, animated: true)
        } catch {
            print("Error sharing PDF: \(error.localizedDescription)")
        }
    }

    // MARK: - Saving

    /// Saves PDF to Files app
    /// - Parameters:
    ///   - pdfData: The PDF data to save
    ///   - fileName: The suggested file name
    ///   - viewController: The view controller to present the document picker from
    static func savePDF(
        _ pdfData: Data,
        fileName: String,
        from viewController: UIViewController
    ) {
        // Create temporary file
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("\(fileName).pdf")

        do {
            try pdfData.write(to: tempURL)

            // Present document picker
            let documentPicker = UIDocumentPickerViewController(forExporting: [tempURL])
            documentPicker.shouldShowFileExtensions = true
            viewController.present(documentPicker, animated: true)
        } catch {
            print("Error saving PDF: \(error.localizedDescription)")
        }
    }
}

// MARK: - View Extension for Getting UIViewController

extension View {
    /// Gets the top-most view controller
    func getTopViewController() -> UIViewController? {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first,
              let rootViewController = window.rootViewController else {
            return nil
        }

        var topController = rootViewController
        while let presentedViewController = topController.presentedViewController {
            topController = presentedViewController
        }

        return topController
    }
}

// MARK: - PDF Renderable View Protocol

/// Protocol for views that can be rendered as PDF
protocol PDFRenderable {
    associatedtype PDFContent: View

    /// Returns the view to be rendered as PDF
    @ViewBuilder
    func pdfContent() -> PDFContent
}
