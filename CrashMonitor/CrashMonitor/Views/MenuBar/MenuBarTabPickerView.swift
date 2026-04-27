import SwiftUI

struct MenuBarTabPickerView: View {
    @Binding var selection: MenuBarTab

    let state: MenuBarTabBarViewState

    var body: some View {
        Picker("Monitor Section", selection: $selection) {
            ForEach(state.items) { item in
                Text(item.title)
                    .tag(item.id)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .tint(Color(red: 0.93, green: 0.66, blue: 0.39))
    }
}
