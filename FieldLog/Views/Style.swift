import SwiftUI

extension Color {
    // Lagoon base palette — https://coolors.co/palette/264653-2a9d8f-e9c46a-f4a261-e76f51
    static let lagoon = rgb(0x264653)
    static let seaGreen = rgb(0x2A9D8F)
    static let sand = rgb(0xE9C46A)
    static let apricot = rgb(0xF4A261)
    static let coral = rgb(0xE76F51)
    static let cream = rgb(0xFFF4DA)

    static let lagoonTint = rgb(0x264653, dark: 0x75D6C8)
    static let ink = rgb(0x17343D, dark: 0xFFF4DA)
    static let paper = rgb(0xF5F8F6, dark: 0x0C2027)
    static let surface = rgb(0xFFFFFF, dark: 0x19343D)
    static let line = rgb(0xD5DADC, dark: 0x425759)
    static let fieldHint = rgb(0x586D73, dark: 0xA2B9BF)
    static let warning = rgb(0xAD4228, dark: 0xFFB5A7)
    static let disabledAction = rgb(0x60757C, dark: 0x425A60)

    static func rgb(_ light: Int, dark: Int? = nil) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? (dark ?? light) : light
            return UIColor(red: CGFloat(hex >> 16) / 255, green: CGFloat((hex >> 8) & 255) / 255,
                           blue: CGFloat(hex & 255) / 255, alpha: 1)
        })
    }
}

extension Outcome {
    var tint: Color {
        switch self {
        case .order: .rgb(0x107747, dark: 0x72E3A5)
        case .followUp: .rgb(0xA45305, dark: 0xFFC36D)
        case .declined: .rgb(0xB6323B, dark: 0xFF999F)
        case .closed: .rgb(0x53657B, dark: 0xB6C8DD)
        }
    }
}

extension View {
    func panel(cornerRadius: CGFloat = 16) -> some View {
        background(Color.surface, in: .rect(cornerRadius: cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(Color.line)
                    .allowsHitTesting(false)
            }
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(enabled ? Color.surface : Color.white)
            .background(enabled ? Color.lagoonTint : Color.disabledAction,
                        in: .rect(cornerRadius: 16))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct ConnectionLabel: View {
    @Environment(SyncCoordinator.self) private var sync

    var body: some View {
        Label(sync.online ? "Online" : "Offline", systemImage: sync.online ? "wifi" : "wifi.slash")
            .font(.caption.weight(.semibold))
            .foregroundStyle(sync.online ? Color.lagoonTint : Outcome.followUp.tint)
            .padding(.horizontal, 11).padding(.vertical, 7)
            .background((sync.online ? Color.lagoonTint : Outcome.followUp.tint).opacity(0.12), in: .capsule)
    }
}
