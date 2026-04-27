import SwiftUI

struct CrashReportRowView: View {
    let state: CrashReportRowViewState
    let isExpanded: Bool
    let isDownloading: Bool
    let onTap: () -> Void
    let onDownload: () -> Void

    // MARK: - Palette

    private let accentOrange  = Color(red: 0.93, green: 0.66, blue: 0.39)
    private let accentCyan    = Color(red: 0.30, green: 0.85, blue: 0.75)
    private let downloadBlue  = Color(red: 0.42, green: 0.68, blue: 1.00)
    private let primaryText   = Color(red: 0.96, green: 0.97, blue: 0.99)
    private let secondaryText = Color(red: 0.60, green: 0.65, blue: 0.74)
    private let surfaceNormal = Color(red: 0.10, green: 0.13, blue: 0.20)
    private let surfaceActive = Color(red: 0.13, green: 0.17, blue: 0.26)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            headerRow
            tagsRow
            commentRow
            if isExpanded {
                expandedActions
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tileBackground)
        .overlay(tileOverlay)
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .onTapGesture(perform: onTap)
        .animation(.easeInOut(duration: 0.2), value: isExpanded)
    }

    // MARK: - Sub-views

    private var headerRow: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(state.email)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(primaryText)
                    if state.isNew {
                        newBadge
                    }
                }
                Text(state.createdDateText)
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(secondaryText)
            }
            Spacer(minLength: 12)
            Text(state.id)
                .font(.system(size: 10).monospaced())
                .foregroundStyle(secondaryText.opacity(0.6))
                .lineLimit(1)
        }
    }

    private var newBadge: some View {
        Text("NEW")
            .font(.system(size: 9, weight: .bold, design: .rounded))
            .foregroundStyle(accentCyan)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(
                Capsule(style: .continuous)
                    .fill(accentCyan.opacity(0.12))
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(accentCyan.opacity(0.28), lineWidth: 1)
                    )
            )
    }

    private var tagsRow: some View {
        HStack(spacing: 6) {
            CrashReportTagView(text: state.deviceModel,       systemImage: "iphone",      accent: accentOrange)
            CrashReportTagView(text: "iOS \(state.osVersion)", systemImage: "gearshape.2", accent: accentOrange)
        }
    }

    @ViewBuilder
    private var commentRow: some View {
        if let comment = state.comment, !comment.isEmpty {
            Text(comment)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(primaryText.opacity(0.85))
        }
    }

    private var expandedActions: some View {
        VStack(spacing: 0) {
            Divider()
                .overlay(Color.white.opacity(0.07))
                .padding(.top, 4)
                .padding(.bottom, 10)
            downloadButton
        }
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private var downloadButton: some View {
        Button(action: onDownload) {
            HStack(spacing: 6) {
                if isDownloading {
                    ProgressView()
                        .controlSize(.small)
                        .tint(secondaryText)
                } else {
                    Image(systemName: "arrow.down.doc.fill")
                        .font(.system(size: 13, weight: .semibold))
                }
                Text(isDownloading ? "Downloading…" : "Download Crash Report")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(isDownloading ? secondaryText : downloadBlue)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(isDownloading
                          ? Color.white.opacity(0.05)
                          : downloadBlue.opacity(0.13))
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .stroke(isDownloading
                                    ? Color.clear
                                    : downloadBlue.opacity(0.25), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(isDownloading)
    }

    private var tileBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(isExpanded ? surfaceActive : surfaceNormal)
    }

    private var tileOverlay: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(
                isExpanded
                    ? Color.white.opacity(0.10)
                    : Color.white.opacity(0.06),
                lineWidth: 1
            )
    }
}

// MARK: - Tag chip

private struct CrashReportTagView: View {
    let text: String
    let systemImage: String
    let accent: Color

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.system(size: 11, weight: .medium, design: .rounded))
            .foregroundStyle(accent)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(
                Capsule(style: .continuous)
                    .fill(accent.opacity(0.12))
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(accent.opacity(0.20), lineWidth: 1)
                    )
            )
    }
}
