import SwiftUI
import UIKit

/// Design tokens for Timezone Easy. Screens use these instead of raw colours and numbers.
/// Style: calm, functional UI with one brand colour (sky blue), soft artwork tints,
/// day/night identity, and short motion that never blocks a tap.
enum TZDesign {

    // MARK: Colours

    enum Colors {
        static let primary = dynamic(light: 0x2F6BF0, dark: 0x7DA7FF, hcLight: 0x1F55D0, hcDark: 0x9DBCFF)
        static let onPrimary = dynamic(light: 0xFFFFFF, dark: 0x0B1020, hcLight: 0xFFFFFF, hcDark: 0x05080F)
        static let background = dynamic(light: 0xF6F7FA, dark: 0x0F1115, hcLight: 0xF3F4F7, hcDark: 0x0C0D11)
        static let surface = dynamic(light: 0xFFFFFF, dark: 0x1B1D22, hcLight: 0xFFFFFF, hcDark: 0x202227)
        static let surfaceSecondary = dynamic(light: 0xEFF0F4, dark: 0x24262C, hcLight: 0xE9EAEF, hcDark: 0x2B2D33)
        static let fill = dynamic(light: 0xEEEFF3, dark: 0x292B32, hcLight: 0xE1E2E8, hcDark: 0x34363D)
        static let separator = dynamic(light: 0xE4E5EB, dark: 0x2E3037, hcLight: 0xC7C8D0, hcDark: 0x50525A)
        static let label = dynamic(light: 0x13151A, dark: 0xFFFFFF, hcLight: 0x111216, hcDark: 0xFFFFFF)
        static let labelSecondary = dynamic(light: 0x62656F, dark: 0xCFD1D8, hcLight: 0x4F525B, hcDark: 0xE1E2E8)
        static let labelTertiary = dynamic(light: 0x858892, dark: 0xA9ACB5, hcLight: 0x6D7079, hcDark: 0xC6C8CF)

        static let success = dynamic(light: 0x2FA75B, dark: 0x59D17E, hcLight: 0x1F8745, hcDark: 0x72E493)
        static let warning = dynamic(light: 0xE67E17, dark: 0xFFA04A, hcLight: 0xB85F08, hcDark: 0xFFB46E)
        static let error = dynamic(light: 0xD93D43, dark: 0xFF6468, hcLight: 0xB8242C, hcDark: 0xFF8588)
        static let info = dynamic(light: 0x6A5BE0, dark: 0xA79BFF, hcLight: 0x5143C4, hcDark: 0xBCB3FF)

        /// Pro accent (used only for Pro badges and the paywall).
        static let pro = dynamic(light: 0xF2A60C, dark: 0xFFC44D, hcLight: 0xC98500, hcDark: 0xFFD47A)

        static var primarySoft: Color { primary.opacity(0.12) }

        /// Contact status → semantic colour.
        static func status(_ name: String) -> Color {
            switch name {
            case "green": return success
            case "orange": return warning
            case "blue": return info
            case "red": return error
            default: return labelSecondary
            }
        }
    }

    // MARK: Illustration tints (artwork only)

    enum Illustration {
        static let mint = dynamic(light: 0xCFF5DF, dark: 0x1D4A34, hcLight: 0xA9E8C0, hcDark: 0x2A6447)
        static let lavender = dynamic(light: 0xE6E9FF, dark: 0x2A2F5E, hcLight: 0xD0D5FF, hcDark: 0x3D447F)
        static let peach = dynamic(light: 0xFFD9BD, dark: 0x55301D, hcLight: 0xFFC597, hcDark: 0x704029)
        static let butter = dynamic(light: 0xFFE89A, dark: 0x203C60, hcLight: 0xF5D34D, hcDark: 0x294C78)

        /// Sky colours for the day/night artwork and the 24h ruler.
        static let daySky = dynamic(light: 0xDDEBFF, dark: 0x1E3557, hcLight: 0xC6DCFF, hcDark: 0x284672)
        static let dayBand = dynamic(light: 0xFFE7A3, dark: 0x5B4A1E, hcLight: 0xF7D366, hcDark: 0x6E5A22)
        static let dusk = dynamic(light: 0xFFCBA8, dark: 0x5A3324, hcLight: 0xFFB487, hcDark: 0x70412E)
        static let night = dynamic(light: 0x2C3263, dark: 0x2B3270, hcLight: 0x232856, hcDark: 0x3A4290)
        static let sun = dynamic(light: 0xFFC53D, dark: 0xFFCF5C, hcLight: 0xF0AE00, hcDark: 0xFFD978)
        static let moon = dynamic(light: 0xF4F1FF, dark: 0xE6E2FF, hcLight: 0xFFFFFF, hcDark: 0xFFFFFF)
        static let work = dynamic(light: 0x7FCF9C, dark: 0x3E9A63, hcLight: 0x4FB377, hcDark: 0x5BC283)

        static let palette: [Color] = [mint, butter, peach, lavender]

        /// Stable tint for an item from its id.
        static func tint(for id: String) -> Color {
            let sum = id.unicodeScalars.reduce(0) { $0 + Int($1.value) }
            return palette[sum % palette.count]
        }
    }

    // MARK: Type

    enum Typography {
        static let largeTitle = Font.system(.largeTitle, design: .rounded).weight(.heavy)
        static let screenTitle = Font.system(.title2, design: .rounded).weight(.heavy)
        static let title = Font.system(.title, design: .rounded).weight(.heavy)
        static let clockLarge = Font.system(size: 44, weight: .heavy, design: .rounded).monospacedDigit()
        static let clock = Font.system(.title3, design: .rounded).weight(.bold).monospacedDigit()
        static let headline = Font.system(.headline, design: .rounded).weight(.bold)
        static let body = Font.system(.body, design: .rounded)
        static let subheadline = Font.system(.subheadline, design: .rounded)
        static let subheadlineBold = Font.system(.subheadline, design: .rounded).weight(.semibold)
        static let footnote = Font.system(.footnote, design: .rounded)
        static let caption = Font.system(.caption, design: .rounded).weight(.medium)
        static let sectionCaption = Font.system(.caption, design: .rounded).weight(.bold)
    }

    // MARK: Layout

    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let s: CGFloat = 12
        static let m: CGFloat = 16
        static let l: CGFloat = 20
        static let section: CGFloat = 26
        static let screen: CGFloat = 20
        static let minTap: CGFloat = 44
        static let primaryControl: CGFloat = 52
    }

    enum Radius {
        static let tile: CGFloat = 12
        static let card: CGFloat = 20
        static let largeTile: CGFloat = 24
        static let sheet: CGFloat = 28
    }

    enum Border {
        static let hairline: CGFloat = 0.5
        static let regular: CGFloat = 1
        static let selected: CGFloat = 2
    }

    // MARK: Motion

    enum Motion {
        static var reduceMotion: Bool { UIAccessibility.isReduceMotionEnabled }

        static var quick: Animation? { reduceMotion ? nil : .easeOut(duration: 0.16) }
        static var standard: Animation? { reduceMotion ? nil : .easeInOut(duration: 0.24) }
        static var spring: Animation? { reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.86) }
    }

    // MARK: Helpers

    static func dynamic(light: UInt32, dark: UInt32, hcLight: UInt32, hcDark: UInt32) -> Color {
        Color(UIColor { traits in
            let isDark = traits.userInterfaceStyle == .dark
            let isHighContrast = traits.accessibilityContrast == .high
            switch (isDark, isHighContrast) {
            case (false, false): return UIColor(hex: light)
            case (true, false): return UIColor(hex: dark)
            case (false, true): return UIColor(hex: hcLight)
            case (true, true): return UIColor(hex: hcDark)
            }
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension View {
    /// Applies an animation only when Reduce Motion is off.
    func tzAnimation<V: Equatable>(_ animation: Animation?, value: V) -> some View {
        self.animation(animation, value: value)
    }

    /// The one soft elevation style (lighter in dark mode).
    func tzElevation() -> some View {
        modifier(TZElevation())
    }
}

private struct TZElevation: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    func body(content: Content) -> some View {
        if colorScheme == .dark {
            content.shadow(color: .black.opacity(0.4), radius: 2, y: 1)
        } else {
            content.shadow(color: .black.opacity(0.07), radius: 8, y: 4)
        }
    }
}
