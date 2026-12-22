import Foundation
import Combine
import UserMessagingPlatform

@MainActor
final class AdConsentManager: ObservableObject {
    static let shared = AdConsentManager()
    
    @Published var canRequestAds: Bool = false
    
    private init() {
        self.canRequestAds = ConsentInformation.shared.canRequestAds
    }
    
    func gatherConsent() {
        let parameters = RequestParameters()
        
        // For testing purposes, you can uncomment and configure this:
        // let debugSettings = UMPDebugSettings()
        // debugSettings.testDeviceIdentifiers = ["TEST-DEVICE-HASHED-ID"]
        // debugSettings.geography = .EEA
        // parameters.debugSettings = debugSettings
        
        ConsentInformation.shared.requestConsentInfoUpdate(with: parameters) { [weak self] error in
            if let error = error {
                #if DEBUG
                print("Error requesting consent info update: \(error.localizedDescription)")
                #endif
                // Usually means no consent message is published in AdMob (Privacy & messaging).
                // Fall back to serving ads instead of staying silent forever; once a message
                // is published, the normal consent result takes over.
                Task { @MainActor in
                    self?.canRequestAds = true
                }
                return
            }
            
            // The consent information state was updated.
            // You are now ready to check if a form is available.
            Task { @MainActor in
                self?.loadAndPresentIfRequired()
            }
        }
    }
    
    private func loadAndPresentIfRequired() {
        ConsentForm.loadAndPresentIfRequired(from: nil) { [weak self] error in
            if let error = error {
                #if DEBUG
                print("Error loading or presenting UMP consent form: \(error.localizedDescription)")
                #endif
            }
            
            self?.updateConsentState()
        }
    }
    
    private func updateConsentState() {
        self.canRequestAds = ConsentInformation.shared.canRequestAds
    }
}
