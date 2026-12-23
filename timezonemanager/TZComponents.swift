import SwiftUI

// MARK: - Buttons

struct TZPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(TZDesign.Typography.headline)
            .multilineTextAlignment(.center)
            // Pinned buttons stop growing before they push the content off the screen.
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .foregroundStyle(TZDesign.Colors.onPrimary)
            .frame(maxWidth: .infinity, minHeight: TZDesign.Spacing.primaryControl)
            .padding(.horizontal, TZDesign.Spacing.m)
            .background(TZDesign.Colors.primary.opacity(isEnabled ? 1 : 0.4),
                        in: RoundedRectangle(cornerRadius: TZDesign.Radius.card, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(TZDesign.Motion.quick, value: configuration.isPressed)
            .contentShape(Rectangle())
    }
}

struct TZSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(TZDesign.Typography.headline)
            .multilineTextAlignment(.center)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .foregroundStyle(TZDesign.Colors.primary)
            .frame(maxWidth: .infinity, minHeight: TZDesign.Spacing.primaryControl)
            .padding(.horizontal, TZDesign.Spacing.m)
            .background(TZDesign.Colors.primarySoft,
                        in: RoundedRectangle(cornerRadius: TZDesign.Radius.card, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(TZDesign.Motion.quick, value: configuration.isPressed)
            .contentShape(Rectangle())
    }
}

/// Round icon button (e.g. "add city").
struct TZIconButton: View {
    let systemImage: String
    let accessibilityLabel: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(TZDesign.Colors.onPrimary)
                .frame(width: TZDesign.Spacing.minTap, height: TZDesign.Spacing.minTap)
                .background(TZDesign.Colors.primary, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
}

// MARK: - Surfaces

extension View {
    /// Standard card: surface fill, card radius, hairline border, soft elevation.
    func tzCard(padding: CGFloat = TZDesign.Spacing.m) -> some View {
        self
            .padding(padding)
            .background(TZDesign.Colors.surface,
                        in: RoundedRectangle(cornerRadius: TZDesign.Radius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: TZDesign.Radius.card, style: .continuous)
                    .stroke(TZDesign.Colors.separator, lineWidth: TZDesign.Border.hairline)
            )
            .tzElevation()
    }

    /// Items enter with an 8pt rise and fade.
    func tzEntrance(delay: Double = 0) -> some View {
        modifier(TZEntrance(delay: delay))
    }
}

private struct TZEntrance: ViewModifier {
    let delay: Double
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .offset(y: shown ? 0 : 8)
            .opacity(shown ? 1 : 0.65)
            .onAppear {
                guard !shown else { return }
                if let animation = TZDesign.Motion.standard {
                    withAnimation(animation.delay(delay)) { shown = true }
                } else {
                    shown = true
                }
            }
    }
}

// MARK: - Headers

struct TZSectionHeader: View {
    let title: LocalizedStringKey
    var trailing: AnyView? = nil

    var body: some View {
        HStack(alignment: .center) {
            Text(title)
                .textCase(.uppercase)
                .font(TZDesign.Typography.sectionCaption)
                .foregroundStyle(TZDesign.Colors.labelTertiary)
                .tracking(0.6)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let trailing { trailing }
        }
    }
}

struct TZScreenHeader: View {
    let title: LocalizedStringKey
    var subtitle: LocalizedStringKey? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: TZDesign.Spacing.xxs) {
            Text(title)
                .font(TZDesign.Typography.largeTitle)
                .foregroundStyle(TZDesign.Colors.label)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(TZDesign.Typography.subheadline)
                    .foregroundStyle(TZDesign.Colors.labelSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Pills

struct TZPill: View {
    let title: Text
    var emoji: String? = nil
    var systemImage: String? = nil
    let isSelected: Bool
    let action: () -> Void

    init(title: LocalizedStringKey, emoji: String? = nil, systemImage: String? = nil, isSelected: Bool, action: @escaping () -> Void) {
        self.title = Text(title)
        self.emoji = emoji
        self.systemImage = systemImage
        self.isSelected = isSelected
        self.action = action
    }

    /// For names people typed (groups, people): shown as written, never translated.
    init(verbatimTitle: String, emoji: String? = nil, systemImage: String? = nil, isSelected: Bool, action: @escaping () -> Void) {
        self.title = Text(verbatim: verbatimTitle)
        self.emoji = emoji
        self.systemImage = systemImage
        self.isSelected = isSelected
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: TZDesign.Spacing.xxs) {
                if let emoji { Text(emoji) }
                if let systemImage {
                    Image(systemName: systemImage).font(.system(size: 12, weight: .bold))
                }
                title
            }
            .font(TZDesign.Typography.subheadlineBold)
            .foregroundStyle(isSelected ? TZDesign.Colors.onPrimary : TZDesign.Colors.label)
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .background(isSelected ? TZDesign.Colors.primary : TZDesign.Colors.fill, in: Capsule())
            // 36pt pill, 44pt touch target.
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .animation(TZDesign.Motion.quick, value: isSelected)
    }
}

struct TZProBadge: View {
    var body: some View {
        Text("PRO")
            .font(.system(size: 10, weight: .heavy, design: .rounded))
            .foregroundStyle(Color.black.opacity(0.8))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(TZDesign.Colors.pro, in: Capsule())
            .accessibilityLabel("Pro feature")
    }
}

// MARK: - State view

/// Loading / empty / error state: artwork, a short message and at most two actions.
struct TZStateView<Artwork: View>: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    var primaryTitle: LocalizedStringKey? = nil
    var primaryAction: (() -> Void)? = nil
    var secondaryTitle: LocalizedStringKey? = nil
    var secondaryAction: (() -> Void)? = nil
    @ViewBuilder let artwork: () -> Artwork

    var body: some View {
        VStack(spacing: TZDesign.Spacing.m) {
            artwork()
                .accessibilityHidden(true)

            VStack(spacing: TZDesign.Spacing.xs) {
                Text(title)
                    .font(TZDesign.Typography.headline)
                    .foregroundStyle(TZDesign.Colors.label)
                Text(message)
                    .font(TZDesign.Typography.subheadline)
                    .foregroundStyle(TZDesign.Colors.labelSecondary)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)

            if let primaryTitle, let primaryAction {
                Button(primaryTitle, action: primaryAction)
                    .buttonStyle(TZPrimaryButtonStyle())
            }
            if let secondaryTitle, let secondaryAction {
                Button(secondaryTitle, action: secondaryAction)
                    .buttonStyle(TZSecondaryButtonStyle())
            }
        }
        .frame(maxWidth: .infinity)
        .tzCard(padding: TZDesign.Spacing.l)
    }
}

// MARK: - Settings-style rows

struct TZRowIcon: View {
    let systemImage: String
    let tint: Color

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(TZDesign.Colors.label.opacity(0.8))
            .frame(width: 30, height: 30)
            .background(tint, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .accessibilityHidden(true)
    }
}

// MARK: - Sheets

extension View {
    /// Shared look for Form/List based sheets.
    func tzFormStyle() -> some View {
        self
            .font(TZDesign.Typography.body)
            .tint(TZDesign.Colors.primary)
            .scrollContentBackground(.hidden)
            .background(TZDesign.Colors.background.ignoresSafeArea())
            .dragDismissesKeyboard()
    }

    /// Dragging the screen always closes the keyboard, even when the content is too short to scroll.
    /// Forms and lists close it right away; chats follow the finger (`.interactively`).
    func dragDismissesKeyboard(_ mode: ScrollDismissesKeyboardMode = .immediately) -> some View {
        scrollDismissesKeyboard(mode).scrollBounceBehavior(.always)
    }
}

/// A place at the top of a sheet: flag tile, name, details and its local day.
struct TZPlaceHeader: View {
    let flag: String
    let title: String
    let subtitle: String
    let timeZone: TimeZone?
    let tintID: String
    var now: Date = AppClock.now()

    @AppStorage("workStartHour") private var workStartHour: Int = 9
    @AppStorage("workEndHour") private var workEndHour: Int = 18

    var body: some View {
        VStack(alignment: .leading, spacing: TZDesign.Spacing.s) {
            HStack(spacing: TZDesign.Spacing.s) {
                Text(flag)
                    .font(.system(size: 30))
                    .frame(width: 58, height: 58)
                    .background(TZDesign.Illustration.tint(for: tintID),
                                in: RoundedRectangle(cornerRadius: TZDesign.Radius.tile, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: title)
                        .font(TZDesign.Typography.headline)
                        .foregroundStyle(TZDesign.Colors.label)
                    Text(verbatim: subtitle)
                        .font(TZDesign.Typography.footnote)
                        .foregroundStyle(TZDesign.Colors.labelSecondary)
                }
                Spacer(minLength: 0)
                if let timeZone {
                    Text(TimeFormatterService.shared.timeString(from: now, in: timeZone))
                        .font(TZDesign.Typography.clock)
                        .foregroundStyle(TZDesign.Colors.label)
                }
            }
            if let timeZone {
                TZDayRuler(date: now, timeZone: timeZone, workStart: workStartHour, workEnd: workEndHour)
            }
        }
        .tzCard()
        .accessibilityElement(children: .combine)
    }
}

/// A Pro-only option shown to free users: tapping it opens the paywall.
struct TZLockedRow: View {
    let title: LocalizedStringKey
    let systemImage: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: TZDesign.Spacing.s) {
                TZRowIcon(systemImage: systemImage, tint: tint)
                Text(title)
                    .foregroundStyle(TZDesign.Colors.label)
                Spacer()
                TZProBadge()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(TZDesign.Colors.labelTertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens Pro")
    }
}

/// Selectable row with a check circle (groups, participants).
struct TZCheckRow: View {
    let leading: String
    let title: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: TZDesign.Spacing.s) {
                Text(verbatim: leading)
                Text(verbatim: title)
                    .foregroundStyle(TZDesign.Colors.label)
                Spacer()
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(isOn ? TZDesign.Colors.primary : TZDesign.Colors.labelTertiary)
                    .animation(TZDesign.Motion.quick, value: isOn)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Text field inside a card-like row with a leading icon.
struct TZFieldRow: View {
    let placeholder: LocalizedStringKey
    @Binding var text: String
    let systemImage: String
    let tint: Color

    var body: some View {
        HStack(spacing: TZDesign.Spacing.s) {
            TZRowIcon(systemImage: systemImage, tint: tint)
            TextField(placeholder, text: $text)
                .submitLabel(.done)
        }
    }
}
