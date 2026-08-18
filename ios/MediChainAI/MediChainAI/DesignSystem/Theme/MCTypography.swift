import SwiftUI

enum MCTypography {
    static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    static var addressMono: Font {
        .system(size: 12, weight: .medium, design: .monospaced)
    }

    static let hero = display(34, weight: .bold)
    static let title = display(28, weight: .bold)
    static let title2 = display(22, weight: .semibold)
    static let title3 = display(18, weight: .semibold)
    static let headline = body(17, weight: .semibold)
    static let callout = body(16, weight: .regular)
    static let footnote = body(13, weight: .regular)
    static let caption = body(12, weight: .medium)
}
