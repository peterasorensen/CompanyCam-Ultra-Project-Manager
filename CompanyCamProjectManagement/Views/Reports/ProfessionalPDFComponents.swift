//
//  ProfessionalPDFComponents.swift
//  CompanyCamProjectManagement
//
//  Professional PDF layout components for generating report-quality documents
//

import SwiftUI

// MARK: - Professional PDF Document Container

struct ProfessionalPDFDocument<Content: View>: View {
    let title: String
    let subtitle: String
    let generatedDate: Date
    let reportNumber: String?
    let primaryColor: Color
    let accentIcon: String
    @ViewBuilder let content: Content

    init(
        title: String,
        subtitle: String,
        generatedDate: Date = Date(),
        reportNumber: String? = nil,
        primaryColor: Color = .blue,
        accentIcon: String = "doc.text.fill",
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.generatedDate = generatedDate
        self.reportNumber = reportNumber
        self.primaryColor = primaryColor
        self.accentIcon = accentIcon
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            // Professional Header
            PDFReportHeader(
                title: title,
                subtitle: subtitle,
                generatedDate: generatedDate,
                reportNumber: reportNumber,
                primaryColor: primaryColor,
                accentIcon: accentIcon
            )

            // Content
            VStack(alignment: .leading, spacing: 28) {
                content
            }
            .padding(.horizontal, 40)
            .padding(.vertical, 32)

            Spacer(minLength: 40)

            // Professional Footer
            PDFReportFooter(
                primaryColor: primaryColor,
                generatedDate: generatedDate
            )
        }
        .frame(maxWidth: 612) // US Letter width
        .background(Color.white)
    }
}

// MARK: - Professional Report Header

struct PDFReportHeader: View {
    let title: String
    let subtitle: String
    let generatedDate: Date
    let reportNumber: String?
    let primaryColor: Color
    let accentIcon: String

    var body: some View {
        VStack(spacing: 0) {
            // Top brand bar
            Rectangle()
                .fill(primaryColor)
                .frame(height: 8)

            // Header content
            HStack(alignment: .top, spacing: 20) {
                // Icon section
                VStack {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(primaryColor.opacity(0.15))
                            .frame(width: 64, height: 64)

                        Image(systemName: accentIcon)
                            .font(.system(size: 32, weight: .medium))
                            .foregroundColor(primaryColor)
                    }
                }
                .padding(.top, 8)

                // Title section
                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.black)
                        .lineLimit(2)

                    Text(subtitle)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Color.gray)
                        .lineLimit(1)

                    HStack(spacing: 16) {
                        Label {
                            Text(generatedDate.formatted(date: .abbreviated, time: .omitted))
                                .font(.system(size: 11, weight: .medium))
                        } icon: {
                            Image(systemName: "calendar")
                                .font(.system(size: 10))
                        }
                        .foregroundColor(Color.gray)

                        if let reportNumber = reportNumber {
                            Label {
                                Text("Report #\(reportNumber)")
                                    .font(.system(size: 11, weight: .medium))
                            } icon: {
                                Image(systemName: "number")
                                    .font(.system(size: 10))
                            }
                            .foregroundColor(Color.gray)
                        }
                    }
                    .padding(.top, 4)
                }

                Spacer()

                // Company logo placeholder
                VStack(alignment: .trailing, spacing: 4) {
                    Text("CompanyCam")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(primaryColor)

                    Text("Project Management")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(Color.gray)
                }
                .padding(.top, 8)
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 24)
            .background(Color(.systemGray6).opacity(0.3))

            // Bottom accent line
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [primaryColor.opacity(0.6), primaryColor.opacity(0.1)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 3)
        }
    }
}

// MARK: - Professional Report Footer

struct PDFReportFooter: View {
    let primaryColor: Color
    let generatedDate: Date

    var body: some View {
        VStack(spacing: 0) {
            // Top divider
            Rectangle()
                .fill(Color.gray.opacity(0.2))
                .frame(height: 1)

            // Footer content
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("CompanyCam Project Management")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.black)

                    Text("Professional Project Documentation & Reporting")
                        .font(.system(size: 9))
                        .foregroundColor(Color.gray)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("Generated: \(generatedDate.formatted(date: .abbreviated, time: .shortened))")
                        .font(.system(size: 9))
                        .foregroundColor(Color.gray)

                    HStack(spacing: 4) {
                        Image(systemName: "shield.checkered")
                            .font(.system(size: 8))
                        Text("Confidential & Proprietary")
                            .font(.system(size: 8, weight: .medium))
                    }
                    .foregroundColor(primaryColor)
                }
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 16)
            .background(Color(.systemGray6).opacity(0.3))

            // Bottom accent bar
            Rectangle()
                .fill(primaryColor)
                .frame(height: 4)
        }
    }
}

// MARK: - Professional Section Header

struct PDFSectionHeader: View {
    let title: String
    let icon: String?
    let accentColor: Color

    init(title: String, icon: String? = nil, accentColor: Color = .blue) {
        self.title = title
        self.icon = icon
        self.accentColor = accentColor
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(accentColor)
                        .frame(width: 24)
                }

                Text(title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.black)

                Spacer()
            }
            .padding(.bottom, 8)

            // Accent underline
            HStack {
                Rectangle()
                    .fill(accentColor)
                    .frame(width: 40, height: 3)
                    .cornerRadius(1.5)

                Rectangle()
                    .fill(accentColor.opacity(0.2))
                    .frame(height: 1)
            }
        }
    }
}

// MARK: - Professional Detail Table

struct PDFDetailTable: View {
    let items: [(String, String)]
    let columns: Int

    init(items: [(String, String)], columns: Int = 2) {
        self.items = items
        self.columns = columns
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                HStack(spacing: 16) {
                    // Label
                    Text(item.0)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color(white: 0.4))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(minWidth: 140)

                    // Value
                    Text(item.1)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(index % 2 == 0 ? Color(.systemGray6).opacity(0.4) : Color.clear)

                if index < items.count - 1 {
                    Divider()
                        .background(Color.gray.opacity(0.2))
                }
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        )
        .cornerRadius(8)
    }
}

// MARK: - Professional Summary Box

struct PDFSummaryBox: View {
    let title: String
    let value: String
    let icon: String
    let accentColor: Color
    let backgroundColor: Color?

    init(
        title: String,
        value: String,
        icon: String,
        accentColor: Color,
        backgroundColor: Color? = nil
    ) {
        self.title = title
        self.value = value
        self.icon = icon
        self.accentColor = accentColor
        self.backgroundColor = backgroundColor
    }

    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                Circle()
                    .fill(accentColor.opacity(0.15))
                    .frame(width: 48, height: 48)

                Image(systemName: icon)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(accentColor)
            }

            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Color(white: 0.4))
                    .textCase(.uppercase)
                    .tracking(0.5)

                Text(value)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(accentColor)
            }

            Spacer()
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(backgroundColor ?? accentColor.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(accentColor.opacity(0.3), lineWidth: 1.5)
        )
    }
}

// MARK: - Professional Info Box

struct PDFInfoBox: View {
    let title: String
    let message: String
    let icon: String
    let type: InfoBoxType

    enum InfoBoxType {
        case info, warning, success, alert

        var color: Color {
            switch self {
            case .info: return .blue
            case .warning: return .orange
            case .success: return .green
            case .alert: return .red
            }
        }

        var backgroundColor: Color {
            color.opacity(0.08)
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(type.color)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.black)

                Text(message)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundColor(Color(white: 0.3))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(type.backgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(type.color.opacity(0.3), lineWidth: 1.5)
        )
    }
}

// MARK: - Professional Stats Grid

struct PDFStatsGrid: View {
    let stats: [(title: String, value: String, icon: String, color: Color)]

    var body: some View {
        let columns = [
            GridItem(.flexible(), spacing: 16),
            GridItem(.flexible(), spacing: 16)
        ]

        LazyVGrid(columns: columns, spacing: 16) {
            ForEach(Array(stats.enumerated()), id: \.offset) { _, stat in
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: stat.icon)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(stat.color)

                        Text(stat.title)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(Color(white: 0.4))
                            .textCase(.uppercase)
                            .tracking(0.3)
                    }

                    Text(stat.value)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.black)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(stat.color.opacity(0.06))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(stat.color.opacity(0.2), lineWidth: 1)
                )
            }
        }
    }
}

// MARK: - Professional Divider

struct PDFDivider: View {
    let color: Color
    let thickness: CGFloat

    init(color: Color = .gray, thickness: CGFloat = 1) {
        self.color = color
        self.thickness = thickness
    }

    var body: some View {
        Rectangle()
            .fill(color.opacity(0.2))
            .frame(height: thickness)
    }
}

// MARK: - Professional Photo Grid for PDF

struct PDFPhotoGrid: View {
    let photos: [(image: String?, caption: String, hasDamage: Bool)]
    let columns: Int

    init(photos: [(image: String?, caption: String, hasDamage: Bool)], columns: Int = 2) {
        self.photos = photos
        self.columns = columns
    }

    var body: some View {
        let gridColumns = Array(repeating: GridItem(.flexible(), spacing: 16), count: columns)

        LazyVGrid(columns: gridColumns, spacing: 16) {
            ForEach(Array(photos.enumerated()), id: \.offset) { index, photo in
                VStack(alignment: .leading, spacing: 8) {
                    // Photo placeholder
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.gray.opacity(0.15))
                            .aspectRatio(4/3, contentMode: .fit)

                        VStack(spacing: 8) {
                            Image(systemName: "photo")
                                .font(.system(size: 32))
                                .foregroundColor(.gray.opacity(0.5))

                            Text("Photo \(index + 1)")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(Color(white: 0.4))
                        }

                        if photo.hasDamage {
                            VStack {
                                HStack {
                                    Spacer()
                                    HStack(spacing: 4) {
                                        Image(systemName: "exclamationmark.triangle.fill")
                                            .font(.system(size: 10))
                                        Text("Damage")
                                            .font(.system(size: 10, weight: .bold))
                                    }
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(Color.red)
                                    )
                                    .padding(8)
                                }
                                Spacer()
                            }
                        }
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(Color.gray.opacity(0.2), lineWidth: 1)
                    )

                    // Caption
                    Text(photo.caption)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(Color(white: 0.4))
                        .lineLimit(2)
                }
            }
        }
    }
}
