import SwiftUI

enum MCPalette {
    static let radius: CGFloat = 12

    static let primaryLight = Color(hex: 0x0B5FFF)
    static let primaryDark = Color(hex: 0x3377FF)
    static let accentLight = Color(hex: 0x00C2A8)
    static let accentDark = Color(hex: 0x14C4B0)
    static let medical950 = Color(hex: 0x0A1F52)

    static let backgroundLight = Color(hsl: 210, s: 40, l: 98)
    static let backgroundDark = Color(hsl: 222, s: 47, l: 6)
    static let foregroundLight = Color(hsl: 222, s: 47, l: 11)
    static let foregroundDark = Color(hsl: 210, s: 40, l: 98)
    static let cardLight = Color.white
    static let cardDark = Color(hsl: 222, s: 40, l: 9)
    static let mutedForegroundLight = Color(hsl: 215, s: 16, l: 42)
    static let mutedForegroundDark = Color(hsl: 215, s: 16, l: 70)
    static let destructiveLight = Color(hsl: 0, s: 84, l: 55)
    static let destructiveDark = Color(hsl: 0, s: 62, l: 55)
    static let secondaryLight = Color(hsl: 210, s: 40, l: 96)
    static let secondaryDark = Color(hsl: 217, s: 25, l: 14)
    static let mutedLight = Color(hsl: 210, s: 30, l: 96)
    static let mutedDark = Color(hsl: 217, s: 25, l: 14)
    static let borderLight = Color(hsl: 214, s: 32, l: 91)
    static let borderDark = Color(hsl: 217, s: 25, l: 18)

    static let medical: [Int: UInt32] = [
        50: 0xEEF5FF, 100: 0xD9E8FF, 200: 0xBCD8FF, 300: 0x8EBFFF,
        400: 0x599CFF, 500: 0x0B5FFF, 600: 0x004EEB, 700: 0x003FD1,
        800: 0x0435AA, 900: 0x0A3185, 950: 0x0A1F52
    ]

    static let teal: [Int: UInt32] = [
        50: 0xEDFFFB, 100: 0xC2FFF4, 200: 0x84FFEA, 300: 0x3FFADA,
        400: 0x0BE6C4, 500: 0x00C2A8, 600: 0x009C8A, 700: 0x007C70,
        800: 0x02625A, 900: 0x06514B, 950: 0x003230
    ]

    static func medical(_ stop: Int) -> Color {
        Color(hex: medical[stop] ?? 0x0B5FFF)
    }

    static func teal(_ stop: Int) -> Color {
        Color(hex: teal[stop] ?? 0x00C2A8)
    }

    static func navTint(for scheme: ColorScheme) -> Color {
        scheme == .dark ? medical950 : primaryLight
    }

    static func glassShadow(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.black.opacity(0.35)
            : Color(hex: 0x0B5FFF).opacity(0.08)
    }
}

struct MCTheme: Equatable {
    var isDark: Bool

    var primary: Color { isDark ? MCPalette.primaryDark : MCPalette.primaryLight }
    var accent: Color { isDark ? MCPalette.accentDark : MCPalette.accentLight }
    var background: Color { isDark ? MCPalette.backgroundDark : MCPalette.backgroundLight }
    var foreground: Color { isDark ? MCPalette.foregroundDark : MCPalette.foregroundLight }
    var card: Color { isDark ? MCPalette.cardDark : MCPalette.cardLight }
    var mutedForeground: Color { isDark ? MCPalette.mutedForegroundDark : MCPalette.mutedForegroundLight }
    var destructive: Color { isDark ? MCPalette.destructiveDark : MCPalette.destructiveLight }
    var secondary: Color { isDark ? MCPalette.secondaryDark : MCPalette.secondaryLight }
    var muted: Color { isDark ? MCPalette.mutedDark : MCPalette.mutedLight }
    var border: Color { isDark ? MCPalette.borderDark : MCPalette.borderLight }
    var navTint: Color { isDark ? MCPalette.medical950 : MCPalette.primaryLight }
    var glassShadow: Color {
        isDark ? Color.black.opacity(0.35) : Color(hex: 0x0B5FFF).opacity(0.08)
    }

    static func resolve(_ scheme: ColorScheme) -> MCTheme {
        MCTheme(isDark: scheme == .dark)
    }
}

private struct MCThemeKey: EnvironmentKey {
    static let defaultValue = MCTheme(isDark: false)
}

extension EnvironmentValues {
    var mcTheme: MCTheme {
        get { self[MCThemeKey.self] }
        set { self[MCThemeKey.self] = newValue }
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }

    /// CSS-style HSL. `s` and `l` are 0…100.
    init(hsl h: Double, s: Double, l: Double, opacity: Double = 1) {
        let sat = s / 100
        let light = l / 100
        let c = (1 - abs(2 * light - 1)) * sat
        let x = c * (1 - abs((h / 60).truncatingRemainder(dividingBy: 2) - 1))
        let m = light - c / 2
        let (r1, g1, b1): (Double, Double, Double)
        switch h {
        case ..<60: (r1, g1, b1) = (c, x, 0)
        case ..<120: (r1, g1, b1) = (x, c, 0)
        case ..<180: (r1, g1, b1) = (0, c, x)
        case ..<240: (r1, g1, b1) = (0, x, c)
        case ..<300: (r1, g1, b1) = (x, 0, c)
        default: (r1, g1, b1) = (c, 0, x)
        }
        self.init(red: r1 + m, green: g1 + m, blue: b1 + m, opacity: opacity)
    }
}

extension RecordType {
    func chipForeground(isDark: Bool) -> Color {
        switch self {
        case .lab:
            return isDark ? Color(hex: 0x7DD3FC) : Color(hex: 0x0369A1)
        case .prescription:
            return isDark ? Color(hex: 0xC4B5FD) : Color(hex: 0x6D28D9)
        case .imaging:
            return isDark ? Color(hex: 0xFCD34D) : Color(hex: 0x92400E)
        case .discharge:
            return isDark ? Color(hex: 0x5EEAD4) : Color(hex: 0x0F766E)
        case .other:
            return isDark ? MCPalette.mutedForegroundDark : MCPalette.mutedForegroundLight
        }
    }

    func chipBackground(isDark: Bool) -> Color {
        switch self {
        case .lab: return Color(hex: 0x0EA5E9).opacity(0.15)
        case .prescription: return Color(hex: 0x8B5CF6).opacity(0.15)
        case .imaging: return Color(hex: 0xF59E0B).opacity(0.15)
        case .discharge: return Color(hex: 0x14B8A6).opacity(0.15)
        case .other: return isDark ? MCPalette.mutedDark : MCPalette.mutedLight
        }
    }
}
