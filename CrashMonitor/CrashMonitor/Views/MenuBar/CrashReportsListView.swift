import SwiftUI

struct CrashReportsListView: View {
    let rows: [CrashReportRowViewState]
    let downloadingCrashLogID: String?
    let popoverSessionID: Int
    let onDownloadCrashLog: (String) -> Void

    @State private var expandedID: String?

    // Group rows by day, preserving the original ordering (most recent first)
    private var dayGroups: [(label: String, rows: [CrashReportRowViewState])] {
        var seen: [String: Int] = [:]         // dayKey → index in result
        var result: [(label: String, key: String, rows: [CrashReportRowViewState])] = []

        for row in rows {
            if let idx = seen[row.dayKey] {
                result[idx].rows.append(row)
            } else {
                seen[row.dayKey] = result.count
                result.append((label: row.dayLabel, key: row.dayKey, rows: [row]))
            }
        }

        return result.map { (label: $0.label, rows: $0.rows) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(Array(dayGroups.enumerated()), id: \.element.label) { idx, group in
                    dateSeparator(label: group.label, isFirst: idx == 0)
                    VStack(spacing: 8) {
                        ForEach(group.rows) { row in
                            crashRow(row)
                        }
                    }
                }
            }
            .padding(.vertical, 4)
        }
        .onChange(of: popoverSessionID) {
            withAnimation(.easeInOut(duration: 0.2)) { expandedID = nil }
        }
    }
}

// MARK: - Subviews

private extension CrashReportsListView {
    func dateSeparator(label: String, isFirst: Bool) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(Color(red: 0.60, green: 0.65, blue: 0.74))

            Rectangle()
                .fill(Color.white.opacity(0.07))
                .frame(height: 1)
        }
        .padding(.top, isFirst ? 2 : 14)
        .padding(.bottom, 8)
    }

    func crashRow(_ row: CrashReportRowViewState) -> some View {
        CrashReportRowView(
            state: row,
            isExpanded: expandedID == row.id,
            isDownloading: downloadingCrashLogID == row.id,
            onTap: { toggleExpanded(row.id) },
            onDownload: { onDownloadCrashLog(row.id) }
        )
    }
}

// MARK: - Actions

private extension CrashReportsListView {
    func toggleExpanded(_ id: String) {
        withAnimation(.easeInOut(duration: 0.2)) {
            expandedID = expandedID == id ? nil : id
        }
    }
}
