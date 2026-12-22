import SwiftUI

/// Two short steps with a progress bar and Skip, ending inside the app with something to do.
struct OnboardingView: View {
    @Binding var hasSeenOnboarding: Bool
    var onLoadSamples: () -> Void = {}

    @State private var step = 0
    private let stepCount = 2

    var body: some View {
        VStack(spacing: 0) {
            topBar
                .padding(.horizontal, TZDesign.Spacing.screen)
                .padding(.top, TZDesign.Spacing.xs)

            TabView(selection: $step) {
                OnboardingStepOne().tag(0)
                OnboardingStepTwo().tag(1)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(TZDesign.Motion.standard, value: step)

            actions
                .padding(.horizontal, TZDesign.Spacing.screen)
                .padding(.bottom, TZDesign.Spacing.l)
        }
        .background(TZDesign.Colors.background.ignoresSafeArea())
    }

    private var topBar: some View {
        HStack(spacing: TZDesign.Spacing.m) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(TZDesign.Colors.fill)
                    Capsule().fill(TZDesign.Colors.primary)
                        .frame(width: geo.size.width * CGFloat(step + 1) / CGFloat(stepCount))
                        .animation(TZDesign.Motion.standard, value: step)
                }
            }
            .frame(height: 6)
            .accessibilityElement()
            .accessibilityLabel("Step \(step + 1) of \(stepCount)")

            Button("Skip") { finish() }
                .font(TZDesign.Typography.subheadlineBold)
                .foregroundStyle(TZDesign.Colors.labelSecondary)
                .frame(minWidth: TZDesign.Spacing.minTap, minHeight: TZDesign.Spacing.minTap)
                .opacity(step < stepCount - 1 ? 1 : 0)
                .disabled(step >= stepCount - 1)
        }
    }

    @ViewBuilder
    private var actions: some View {
        VStack(spacing: TZDesign.Spacing.s) {
            if step < stepCount - 1 {
                Button("Continue") {
                    withAnimation(TZDesign.Motion.standard) { step += 1 }
                }
                .buttonStyle(TZPrimaryButtonStyle())
            } else {
                Button("Try it with sample people") {
                    onLoadSamples()
                    finish()
                }
                .buttonStyle(TZPrimaryButtonStyle())
                Button("Start empty") { finish() }
                    .buttonStyle(TZSecondaryButtonStyle())
            }
        }
    }

    private func finish() {
        hasSeenOnboarding = true
    }
}

private struct OnboardingStepOne: View {
    // Scrolls only when the text is too big to fit (accessibility sizes).
    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
    }

    private var content: some View {
        VStack(spacing: TZDesign.Spacing.l) {
            Spacer(minLength: 0)
            ZStack(alignment: .bottom) {
                TZSkyArtwork(hour: 10)
                    .frame(height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: TZDesign.Radius.sheet, style: .continuous))
                TZMascot(mood: .greeting, size: 130)
                    .offset(y: 40)
            }
            .padding(.bottom, 40)

            OnboardingText(
                title: "Everyone's time at a glance",
                message: "Add the people you talk to. See their local time, their day and whether it's a good moment to reach them."
            )

            sampleRuler
            Spacer(minLength: 0)
        }
        .padding(.horizontal, TZDesign.Spacing.screen)
    }

    private var sampleRuler: some View {
        VStack(spacing: TZDesign.Spacing.s) {
            ForEach([("🇧🇷", "America/Sao_Paulo"), ("🇯🇵", "Asia/Tokyo")], id: \.1) { item in
                HStack(spacing: TZDesign.Spacing.s) {
                    Text(item.0)
                    TZDayRuler(date: AppClock.now(), timeZone: TimeZone(identifier: item.1) ?? .current, workStart: 9, workEnd: 18)
                }
            }
        }
        .tzCard()
        .accessibilityHidden(true)
    }
}

private struct OnboardingStepTwo: View {
    @State private var preview: Double = 0.25

    // Scrolls only when the text is too big to fit (accessibility sizes).
    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
    }

    private var content: some View {
        VStack(spacing: TZDesign.Spacing.l) {
            Spacer(minLength: 0)
            TZMascot(mood: .thinking, size: 120)

            OnboardingText(
                title: "Plan without the math",
                message: "Slide forward to see everyone's time later, or let the app suggest the best meeting time."
            )

            VStack(alignment: .leading, spacing: TZDesign.Spacing.s) {
                HStack {
                    Text("Tomorrow, 10:00 AM")
                        .font(TZDesign.Typography.headline)
                        .foregroundStyle(TZDesign.Colors.label)
                    Spacer()
                    Text("+12h")
                        .font(TZDesign.Typography.subheadlineBold)
                        .foregroundStyle(TZDesign.Colors.onPrimary)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(TZDesign.Colors.primary, in: Capsule())
                }
                Slider(value: $preview)
                    .tint(TZDesign.Colors.primary)
                Label("Best time: 9:00 AM for everyone", systemImage: "sparkles")
                    .font(TZDesign.Typography.subheadlineBold)
                    .foregroundStyle(TZDesign.Colors.success)
            }
            .tzCard()
            .accessibilityHidden(true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, TZDesign.Spacing.screen)
    }
}

private struct OnboardingText: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey

    var body: some View {
        VStack(spacing: TZDesign.Spacing.xs) {
            Text(title)
                .font(TZDesign.Typography.title)
                .foregroundStyle(TZDesign.Colors.label)
            Text(message)
                .font(TZDesign.Typography.body)
                .foregroundStyle(TZDesign.Colors.labelSecondary)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
}
