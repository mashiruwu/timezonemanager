import SwiftUI
import StoreKit

struct ProPaywallView: View {
    @EnvironmentObject var storeManager: StoreManager
    @Environment(\.dismiss) private var dismiss
    
    var contextText: String?
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background Gradient
                LinearGradient(
                    colors: [Color.purple.opacity(0.8), Color.indigo.opacity(0.9)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 24) {
                    Spacer()
                    
                    VStack(spacing: 8) {
                        Text("Timezone Manager Pro")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                        
                        Text("One purchase. Yours forever.")
                            .font(.headline)
                            .foregroundColor(.white.opacity(0.9))
                    }
                    
                    if let contextText = contextText {
                        Text(contextText)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())
                    }
                    
                    // Glassmorphism Card
                    VStack(alignment: .leading, spacing: 20) {
                        FeatureRow(icon: "infinity", text: "Unlimited cities")
                        FeatureRow(icon: "folder", text: "Groups")
                        FeatureRow(icon: "calendar.badge.exclamationmark", text: "Local holidays")
                        FeatureRow(icon: "bell", text: "Smart availability notifications")
                        FeatureRow(icon: "nosign", text: "No ads")
                    }
                    .padding(24)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .shadow(color: Color.black.opacity(0.15), radius: 10, x: 0, y: 5)
                    .padding(.horizontal, 24)
                    
                    Spacer()
                    
                    if storeManager.isPro {
                        Text("You are a Pro user! 🎉")
                            .font(.headline)
                            .foregroundStyle(.white)
                        
                        Button("Dismiss") {
                            dismiss()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.white)
                        .foregroundColor(.purple)
                    } else if let product = storeManager.products.first {
                        if storeManager.isPurchasing {
                            ProgressView()
                                .progressViewStyle(.circular)
                                .tint(.white)
                                .padding()
                        } else {
                            Button {
                                Task {
                                    await storeManager.purchase(product)
                                }
                            } label: {
                                Text("Unlock Pro — \(product.displayPrice)")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.white)
                                    .foregroundColor(.purple)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    .shadow(color: Color.black.opacity(0.2), radius: 5, x: 0, y: 3)
                            }
                            .padding(.horizontal, 24)
                        }
                        
                        if let error = storeManager.purchaseError {
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red.opacity(0.9))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                        
                        if let message = storeManager.restoreMessage {
                            Text(message)
                                .font(.caption)
                                .foregroundColor(.green.opacity(0.9))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                        
                        Button("Restore Purchases") {
                            Task {
                                await storeManager.restorePurchases()
                            }
                        }
                        .font(.footnote.weight(.medium))
                        .foregroundColor(.white.opacity(0.9))
                        .padding(.bottom, 16)
                    } else {
                        ProgressView("Loading...")
                            .tint(.white)
                            .foregroundColor(.white)
                            .onAppear {
                                Task {
                                    await storeManager.requestProducts()
                                }
                            }
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.white.opacity(0.8))
                            .font(.title3)
                    }
                }
            }
            .onChange(of: storeManager.isPro) { isPro in
                if isPro {
                    dismiss()
                }
            }
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .foregroundColor(.white)
                .font(.title2)
                .frame(width: 32)
            Text(text)
                .font(.system(size: 18, weight: .medium, design: .rounded))
                .foregroundColor(.white)
            Spacer()
        }
    }
}
