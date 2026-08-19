import SwiftUI

enum MCTypography {
    /// Brand mark / gallery only. Prefer the Dynamic Type styles below in screens.
    static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        let style: Font.TextStyle
        switch size {
        case ...12: style = .caption
        case ...13: style = .footnote
        case ...15: style = .subheadline
        case ...17: style = .body
        default: style = .title3
        }
        return .system(style, design: .default).weight(weight)
    }

    static var addressMono: Font {
        .system(.caption, design: .monospaced).weight(.medium)
    }

    static var hero: Font { .system(.largeTitle, design: .rounded).weight(.bold) }
    static var title: Font { .system(.title, design: .rounded).weight(.bold) }
    static var title2: Font { .system(.title2, design: .rounded).weight(.semibold) }
    static var title3: Font { .system(.title3, design: .rounded).weight(.semibold) }
    static var headline: Font { .system(.headline, design: .default) }
    static var callout: Font { .system(.callout, design: .default) }
    static var footnote: Font { .system(.footnote, design: .default) }
    static var caption: Font { .system(.caption, design: .default).weight(.medium) }
    static var caption2: Font { .system(.caption2, design: .default) }
}

enum MCAccessibility {
    /// Design §13 — Dynamic Type through `.xxxLarge`.
    static let maxDynamicType: DynamicTypeSize = .xxxLarge
}
