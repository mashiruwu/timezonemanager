import Foundation
import Combine
import UserMessagingPlatform

@MainActor
final class AdConsentManager: ObservableObject {
    static let shared = AdConsentManager()
    
    @Published var canRequestAds: Bool = false
    
    private init() {
        self.canRequestAds = UMPConsentInformation.sharedInstance.canRequestAds
    }
    
    func gatherConsent() {
        let parameters = UMPRequestParameters()
        
        // For testing purposes, you can uncomment and configure this:
        // let debugSettings = UMPDebugSettings()
        // debugSettings.testDeviceIdentifiers = ["TEST-DEVICE-HASHED-ID"]
        // debugSettings.geography = .EEA
        // parameters.debugSettings = debugSettings
        
        UMPConsentInformation.sharedInstance.requestConsentInfoUpdate(with: parameters) { [weak self] error in
            if let error = error {
                #if DEBUG
                print("Error requesting consent info update: \(error.localizedDescription)")
                #endif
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
        UMPConsentForm.loadAndPresentIfRequired(from: nil) { [weak self] error in
            if let error = error {
                #if DEBUG
                print("Error loading or presenting UMP consent form: \(error.localizedDescription)")
                #endif
            }
            
            self?.updateConsentState()
        }
    }
    
    private func updateConsentState() {
        self.canRequestAds = UMPConsentInformation.sharedInstance.canRequestAds
    }
}
