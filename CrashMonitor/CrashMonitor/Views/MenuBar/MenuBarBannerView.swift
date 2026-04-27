import SwiftUI

struct MenuBarBannerView<Actions: View>: View {
    let state: BannerViewState
    @ViewBuilder let actions: () -> Actions

    private let primaryText = Color(red: 0.96, green: 0.97, blue: 0.99)
    private let secondaryText = Color(red: 0.60, green: 0.65, blue: 0.74)

    init(state: BannerViewState, @ViewBuilder actions: @escaping () -> Actions = { EmptyView() }) {
        self.state = state
        self.actions = actions
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(state.title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(primaryText)

            Text(state.message)
                .font(.system(size: 12, weight: .regular, design: .rounded))
                .foregroundStyle(secondaryText)

            actions()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(accentColor.opacity(0.10))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(accentColor.opacity(0.22), lineWidth: 1)
                )
        )
    }

    private var accentColor: Color {
        switch state.style {
        case .warning:
            return Color(red: 0.93, green: 0.66, blue: 0.39)
        case .error:
            return Color(red: 0.90, green: 0.38, blue: 0.38)
        }
    }
}
