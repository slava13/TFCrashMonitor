import SwiftUI

struct MenuBarContentSectionView: View {
    let state: MenuBarContentViewState
    let downloadingCrashLogID: String?
    let popoverSessionID: Int
    let onDownloadCrashLog: (String) -> Void

    var body: some View {
        switch state {
        case let .loading(message):
            loadingView(message: message)
        case let .empty(title, message):
            emptyView(title: title, message: message)
        case let .list(rows):
            crashList(rows: rows)
        }
    }
}

// MARK: - Subviews

private extension MenuBarContentSectionView {
    func loadingView(message: String) -> some View {
        VStack(spacing: 12) {
            ProgressView()
            Text(message)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    func emptyView(title: String, message: String) -> some View {
        ContentUnavailableView(
            title,
            systemImage: "ladybug",
            description: Text(message)
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    func crashList(rows: [CrashReportRowViewState]) -> some View {
        CrashReportsListView(
            rows: rows,
            downloadingCrashLogID: downloadingCrashLogID,
            popoverSessionID: popoverSessionID,
            onDownloadCrashLog: onDownloadCrashLog
        )
    }
}
