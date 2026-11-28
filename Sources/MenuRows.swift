import SwiftUI

struct EnabledRow: View {
    let settings: AppSettings
    let highlight: MenuHighlight

    var body: some View {
        MenuRow(isHighlighted: highlight.item == StatusMenu.enabledItem) {
            HStack(spacing: 8) {
                Image(systemName: "drop.fill")
                    .resizable()
                    .scaledToFit()
                    .fontWeight(.semibold)
                    .frame(width: 14, height: 14)
                    .foregroundStyle(settings.isEnabled ? Color.white : .primary)
                    .frame(width: StatusMenu.badgeSize, height: StatusMenu.badgeSize)
                    .background(settings.isEnabled ? Color.accentColor : .primary.opacity(0.1), in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Clear Formatting")
                    Text(settings.isEnabled ? "On · copies paste as plain text" : "Off")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

private struct MenuRow<Content: View>: View {
    let isHighlighted: Bool
    @ViewBuilder let content: Content

    var body: some View {
        content
            .foregroundStyle(isHighlighted ? Color(nsColor: .selectedMenuItemTextColor) : .primary)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isHighlighted ? Color(nsColor: .selectedContentBackgroundColor) : .clear, in: .rect(cornerRadius: 8))
            .padding(.horizontal, 5)
            .frame(width: StatusMenu.width)
    }
}
