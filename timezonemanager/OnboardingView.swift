import SwiftUI

struct OnboardingView: View {
    @Binding var hasSeenOnboarding: Bool
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        TabView {
            onboardingPage(
                icon: "globe.americas.fill",
                title: "Know the right time anywhere",
                subtitle: "Track friends, family, clients, or teammates across time zones."
            )
            
            onboardingPage(
                icon: "clock.arrow.2.circlepath",
                title: "Preview future times",
                subtitle: "Scrub forward and instantly see what time it will be everywhere."
            )
            
            VStack(spacing: 24) {
                Spacer()
                Image(systemName: "calendar.badge.clock")
                    .font(.system(size: 80))
                    .foregroundStyle(.purple)
                
                Text("Find better meeting times")
                    .font(.system(size: 28, weight: .bold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.primary)
                
                Text("Get simple suggestions that respect everyone's local time.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                Spacer()
                
                Button {
                    hasSeenOnboarding = true
                } label: {
                    Text("Get Started")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue, in: Capsule())
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 60)
            }
            .tag(2)
        }
        .tabViewStyle(.page(indexDisplayMode: .always))
        .background(background.ignoresSafeArea())
    }

    private var background: Color {
        colorScheme == .dark ? .black : Color(.systemBackground)
    }
    
    private func onboardingPage(icon: String, title: String, subtitle: String) -> some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 80))
                .foregroundStyle(.blue)
            
            Text(title)
                .font(.system(size: 28, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.primary)
            
            Text(subtitle)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
        }
    }
}
