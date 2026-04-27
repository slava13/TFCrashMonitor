import SwiftUI

struct PreferencesPollingSectionView: View {
    let state: PreferencesPollingViewState
    let selectedInterval: Binding<Int>

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Refresh every")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(PreferencesPalette.secondaryText)

            Picker("Refresh every", selection: selectedInterval) {
                ForEach(state.availableIntervals, id: \.self) { interval in
                    Text(interval == 1 ? "1 minute" : "\(interval) minutes").tag(interval)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .tint(PreferencesPalette.accentOrange)
        }
    }
}
