import SwiftUI
import StoreKit

struct ProPaywallView: View {
    @EnvironmentObject var storeManager: StoreManager
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text("Timezone Manager Pro")
                    .font(.largeTitle)
                    .bold()
                    .multilineTextAlignment(.center)
                
                VStack(alignment: .leading, spacing: 16) {
                    FeatureRow(icon: "infinity", text: "Unlimited saved cities")
                    FeatureRow(icon: "folder", text: "Organize cities into groups")
                    FeatureRow(icon: "calendar.badge.exclamationmark", text: "See local holidays")
                    FeatureRow(icon: "bell", text: "Smart availability notifications")
                    FeatureRow(icon: "nosign", text: "Remove ads entirely")
                }
                .padding()
                
                Spacer()
                
                if storeManager.isPro {
                    Text("You are a Pro user! 🎉")
                        .font(.headline)
                        .foregroundStyle(.green)
                    
                    Button("Dismiss") {
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                } else if let product = storeManager.products.first {
                    if storeManager.isPurchasing {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .padding()
                    } else {
                        Button {
                            Task {
                                await storeManager.purchase(product)
                            }
                        } label: {
                            Text("Upgrade for \(product.displayPrice)")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.purple)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                        }
                        .padding(.horizontal)
                    }
                    
                    if let error = storeManager.purchaseError {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    
                    Button("Restore Purchases") {
                        Task {
                            await storeManager.restorePurchases()
                        }
                    }
                    .font(.footnote)
                } else {
                    ProgressView("Loading products...")
                        .onAppear {
                            Task {
                                await storeManager.requestProducts()
                            }
                        }
                }
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.purple)
                .font(.title2)
                .frame(width: 32)
            Text(text)
                .font(.body)
            Spacer()
        }
    }
}
