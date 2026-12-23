import SwiftUI
import StoreKit

struct ProPaywallView: View {
    @EnvironmentObject var storeManager: StoreManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    var contextText: LocalizedStringKey?

    private var perks: [(icon: String, title: LocalizedStringKey, detail: LocalizedStringKey, tint: Color)] {
        // Only sell "No ads" in builds that show ads.
        let ads: [(icon: String, title: LocalizedStringKey, detail: LocalizedStringKey, tint: Color)] = AdMobConfig.isConfigured
            ? [("nosign", "No ads", "A cleaner screen, forever.", TZDesign.Illustration.mint)] : []
        return [
            ("infinity", "Unlimited people & places", "Free keeps up to 5.", TZDesign.Illustration.lavender),
            ("person.2.fill", "Names, emoji and groups", "See Ana, not São Paulo. Filter by Work or Family.", TZDesign.Illustration.mint),
            ("clock.badge.checkmark", "Live availability", "\"Working · 3h left\" right on each card.", TZDesign.Illustration.butter),
            ("bell.fill", "Start-of-work alerts", "A heads-up when someone starts their day.", TZDesign.Illustration.peach),
            ("party.popper.fill", "Holiday hints", "Flags big dates like Christmas and New Year.", TZDesign.Illustration.lavender)
        ] + ads
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: TZDesign.Spacing.l) {
                        // At accessibility sizes the text needs the room more than the picture.
                        if !typeSize.isAccessibilitySize { hero }

                        VStack(spacing: TZDesign.Spacing.xs) {
                            HStack(spacing: 6) {
                                Text("Timezone Easy")
                                    .font(TZDesign.Typography.title)
                                    .foregroundStyle(TZDesign.Colors.label)
                                TZProBadge()
                            }
                            Text("One purchase. Yours forever. No subscription.")
                                .font(TZDesign.Typography.subheadline)
                                .foregroundStyle(TZDesign.Colors.labelSecondary)
                        }
                        .multilineTextAlignment(.center)

                        if let contextText {
                            Label(contextText, systemImage: "lock.open.fill")
                                .font(TZDesign.Typography.subheadlineBold)
                                .foregroundStyle(TZDesign.Colors.primary)
                                .padding(.horizontal, TZDesign.Spacing.m)
                                .padding(.vertical, TZDesign.Spacing.xs)
                                .background(TZDesign.Colors.primarySoft, in: RoundedRectangle(cornerRadius: TZDesign.Radius.card, style: .continuous))
                                .multilineTextAlignment(.center)
                        }

                        VStack(alignment: .leading, spacing: TZDesign.Spacing.m) {
                            ForEach(perks, id: \.icon) { perk in
                                HStack(alignment: .top, spacing: TZDesign.Spacing.s) {
                                    TZRowIcon(systemImage: perk.icon, tint: perk.tint)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(perk.title)
                                            .font(TZDesign.Typography.headline)
                                            .foregroundStyle(TZDesign.Colors.label)
                                        Text(perk.detail)
                                            .font(TZDesign.Typography.footnote)
                                            .foregroundStyle(TZDesign.Colors.labelSecondary)
                                    }
                                    Spacer(minLength: 0)
                                }
                                .accessibilityElement(children: .combine)
                            }
                        }
                        .tzCard(padding: TZDesign.Spacing.l)
                    }
                    .padding(.horizontal, TZDesign.Spacing.screen)
                    .padding(.bottom, TZDesign.Spacing.l)
                }

                purchaseArea
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .padding(.horizontal, TZDesign.Spacing.screen)
                    .padding(.top, TZDesign.Spacing.s)
                    .padding(.bottom, TZDesign.Spacing.xs)
                    .background(TZDesign.Colors.background)
            }
            .background(TZDesign.Colors.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(TZDesign.Colors.labelSecondary)
                    }
                    .accessibilityLabel("Close")
                }
            }
            .onChange(of: storeManager.isPro) { isPro in
                if isPro {
                    dismiss()
                }
            }
        }
    }

    private var hero: some View {
        ZStack(alignment: .bottom) {
            TZSkyArtwork(hour: 9.5)
                .frame(height: 120)
                .clipShape(RoundedRectangle(cornerRadius: TZDesign.Radius.largeTile, style: .continuous))
            TZMascot(mood: .celebrating, size: 90)
                .offset(y: 20)
        }
        .padding(.bottom, 20)
        .padding(.top, TZDesign.Spacing.xs)
    }

    @ViewBuilder
    private var purchaseArea: some View {
        VStack(spacing: TZDesign.Spacing.xs) {
            if storeManager.isPro {
                Label("You're Pro. Thank you!", systemImage: "checkmark.seal.fill")
                    .font(TZDesign.Typography.headline)
                    .foregroundStyle(TZDesign.Colors.success)
                Button("Done") { dismiss() }
                    .buttonStyle(TZPrimaryButtonStyle())
            } else {
                if let product = storeManager.products.first {
                    Button {
                        Task { await storeManager.purchase(product) }
                    } label: {
                        if storeManager.isPurchasing {
                            ProgressView().tint(TZDesign.Colors.onPrimary)
                        } else {
                            Text("Unlock Pro · \(product.displayPrice)")
                        }
                    }
                    .buttonStyle(TZPrimaryButtonStyle())
                    .disabled(storeManager.isPurchasing)
                } else if storeManager.isLoadingProducts {
                    HStack(spacing: TZDesign.Spacing.s) {
                        ProgressView()
                        Text("Loading price…")
                            .font(TZDesign.Typography.subheadline)
                            .foregroundStyle(TZDesign.Colors.labelSecondary)
                    }
                    .frame(minHeight: TZDesign.Spacing.primaryControl)
                } else {
                    Text("Couldn't load the price from the App Store.")
                        .font(TZDesign.Typography.caption)
                        .foregroundStyle(TZDesign.Colors.labelSecondary)
                        .multilineTextAlignment(.center)
                    Button("Try again") {
                        Task { await storeManager.requestProducts() }
                    }
                    .buttonStyle(TZPrimaryButtonStyle())
                    #if DEBUG
                    Button { storeManager.setTestUnlock(true) } label: {
                        Text(verbatim: "Desbloquear para teste (só em debug)")
                    }
                    .font(TZDesign.Typography.subheadlineBold)
                    .frame(minHeight: TZDesign.Spacing.minTap)
                    #endif
                }

                if let error = storeManager.purchaseError {
                    Text(error)
                        .font(TZDesign.Typography.caption)
                        .foregroundStyle(TZDesign.Colors.error)
                        .multilineTextAlignment(.center)
                }
                if let message = storeManager.restoreMessage {
                    Text(message)
                        .font(TZDesign.Typography.caption)
                        .foregroundStyle(TZDesign.Colors.success)
                        .multilineTextAlignment(.center)
                }

                Button("Restore purchases") {
                    Task { await storeManager.restorePurchases() }
                }
                .font(TZDesign.Typography.subheadlineBold)
                .foregroundStyle(TZDesign.Colors.labelSecondary)
                .frame(minHeight: TZDesign.Spacing.minTap)
                .disabled(storeManager.isPurchasing)
            }
        }
        .onAppear { storeManager.clearMessages() }
        .task {
            if storeManager.products.isEmpty && !storeManager.isLoadingProducts {
                await storeManager.requestProducts()
            }
        }
    }
}
