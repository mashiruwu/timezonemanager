import SwiftUI

struct AdBannerView: View {
    var body: some View {
        HStack {
            Spacer()
            VStack(spacing: 4) {
                Text("Ad Placeholder")
                    .font(.caption)
                    .bold()
                    .foregroundStyle(.primary)
                Text("Upgrade to Pro to remove ads.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .background(Color(.systemGray6))
        .cornerRadius(8)
        .padding(.horizontal)
        .padding(.bottom, 8)
    }
}
