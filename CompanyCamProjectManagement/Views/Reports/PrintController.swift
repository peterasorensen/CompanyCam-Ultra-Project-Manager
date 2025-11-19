//
//  PrintController.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/18/25.
//

import SwiftUI
import UIKit

struct PrintController: UIViewControllerRepresentable {
    let printContent: () -> UIView
    let jobName: String

    func makeUIViewController(context: Context) -> UIViewController {
        return UIViewController()
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {
        // Present print controller
        DispatchQueue.main.async {
            let printController = UIPrintInteractionController.shared

            let printInfo = UIPrintInfo(dictionary: nil)
            printInfo.jobName = jobName
            printInfo.outputType = .general
            printInfo.orientation = .portrait

            printController.printInfo = printInfo
            printController.showsNumberOfCopies = true
            printController.showsPageRange = true

            // Create the print formatter with the view content
            let contentView = printContent()
            let renderer = PrintViewRenderer(content: contentView)
            printController.printPageRenderer = renderer

            // Present the print controller
            printController.present(animated: true) { (controller, completed, error) in
                if let error = error {
                    print("Print error: \(error.localizedDescription)")
                }
            }
        }
    }
}

class PrintViewRenderer: UIPrintPageRenderer {
    let content: UIView

    init(content: UIView) {
        self.content = content
        super.init()
    }

    override var paperRect: CGRect {
        // US Letter size: 8.5 x 11 inches at 72 points per inch
        return CGRect(x: 0, y: 0, width: 612, height: 792)
    }

    override var printableRect: CGRect {
        // 0.5 inch margins
        return CGRect(x: 36, y: 36, width: 540, height: 720)
    }

    override var numberOfPages: Int {
        // Calculate number of pages based on content height
        let contentHeight = content.systemLayoutSizeFitting(
            CGSize(width: printableRect.width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height

        return max(1, Int(ceil(contentHeight / printableRect.height)))
    }

    override func drawPage(at pageIndex: Int, in printableRect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }

        // Calculate content size to fit the printable width
        let contentSize = content.systemLayoutSizeFitting(
            CGSize(width: printableRect.width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )

        // Update the content view frame
        content.frame = CGRect(origin: .zero, size: contentSize)
        content.layoutIfNeeded()

        // Save the graphics state
        context.saveGState()

        // Translate to the printable rect origin
        context.translateBy(x: printableRect.origin.x, y: printableRect.origin.y)

        // Calculate the Y offset for the current page
        let pageYOffset = CGFloat(pageIndex) * printableRect.height
        context.translateBy(x: 0, y: -pageYOffset)

        // Render the content view
        content.layer.render(in: context)

        // Restore the graphics state
        context.restoreGState()
    }
}

// Helper to convert SwiftUI views to UIView for printing
struct PrintableView<Content: View>: UIViewRepresentable {
    let content: Content

    func makeUIView(context: Context) -> UIView {
        let hostingController = UIHostingController(rootView: content)
        return hostingController.view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        // No updates needed
    }
}

// Extension to make printing easier from SwiftUI
extension View {
    func printable(jobName: String = "Document") -> some View {
        self.background(
            PrintableHostingView(
                content: self,
                jobName: jobName
            )
        )
    }
}

struct PrintableHostingView<Content: View>: UIViewRepresentable {
    let content: Content
    let jobName: String

    func makeUIView(context: Context) -> UIView {
        return UIView()
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        // No updates needed
    }
}

// Print action helper
struct PrintAction {
    static func print<Content: View>(
        view: Content,
        jobName: String,
        from viewController: UIViewController? = nil
    ) {
        let printController = UIPrintInteractionController.shared

        let printInfo = UIPrintInfo(dictionary: nil)
        printInfo.jobName = jobName
        printInfo.outputType = .general
        printInfo.orientation = .portrait

        printController.printInfo = printInfo
        printController.showsNumberOfCopies = true
        printController.showsPageRange = true

        // Convert SwiftUI view to UIView
        let hostingController = UIHostingController(rootView: view)
        let targetSize = CGSize(width: 540, height: UIView.layoutFittingCompressedSize.height)
        let size = hostingController.view.systemLayoutSizeFitting(
            targetSize,
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )
        hostingController.view.frame = CGRect(origin: .zero, size: size)
        hostingController.view.layoutIfNeeded()

        let renderer = PrintViewRenderer(content: hostingController.view)
        printController.printPageRenderer = renderer

        // Present the print controller
        if let viewController = viewController {
            printController.present(animated: true, completionHandler: nil)
        } else {
            // Find the top view controller
            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let window = windowScene.windows.first,
               let rootViewController = window.rootViewController {
                var topController = rootViewController
                while let presented = topController.presentedViewController {
                    topController = presented
                }
                printController.present(animated: true, completionHandler: nil)
            }
        }
    }
}
