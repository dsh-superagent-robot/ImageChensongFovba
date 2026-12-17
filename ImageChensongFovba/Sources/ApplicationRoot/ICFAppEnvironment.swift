// Architecture: MVIStateMachine
// Layer: Application
import CoreLocation
import Foundation
import SwiftUI
import UIKit

struct ICFPaywallContext: Identifiable, Equatable {
    let id = UUID()
    var icfAllowClose = true
    var icfIsOnboarding = false
}

@MainActor
final class ICFAppEnvironment: ObservableObject {
    let icfFeature: any ICFFeatureAPI
    let icfSettings: ICFSettingsStore
    let icfMembership: ICFMembershipStore
    let icfPermissions: ICFPermissionService
    let icfLocation: ICFLocationService
    let icfAlbum: ICFAlbumStore
    let icfGeneration: ICFGenerationService
    let icfFeedback: ICFFeedbackService
    let icfCameraConfig: ICFCameraConfigStore

    @Published var icfSnapshot: ICFSnapshot = .icfEmpty
    @Published var icfToast: ICFToast?
    @Published var icfPaywall: ICFPaywallContext?
    @Published var icfUnreadFeedback = 0
    @Published var icfHidesTabBar = false
    @Published var icfHasCompletedOnboarding: Bool
    @Published var icfPrivacyAccepted: Bool

    private let icfDefaults: UserDefaults

    init(icfFeature: any ICFFeatureAPI, icfDefaults: UserDefaults = .standard) {
        self.icfFeature = icfFeature
        self.icfDefaults = icfDefaults
        icfSettings = ICFSettingsStore(icfDefaults: icfDefaults)
        icfMembership = ICFMembershipStore(icfDefaults: icfDefaults)
        icfPermissions = ICFPermissionService()
        icfLocation = ICFLocationService()
        icfAlbum = ICFAlbumStore()
        icfGeneration = ICFGenerationService()
        icfFeedback = ICFFeedbackService()
        icfCameraConfig = ICFCameraConfigStore(icfDefaults: icfDefaults)
        if ProcessInfo.processInfo.arguments.contains("-icfResetState") {
            icfDefaults.removeObject(forKey: "icf.onboarding.completed")
            icfDefaults.removeObject(forKey: "icf.privacy.accepted")
        }
        icfHasCompletedOnboarding = icfDefaults.bool(forKey: "icf.onboarding.completed")
        icfPrivacyAccepted = icfDefaults.bool(forKey: "icf.privacy.accepted")
        if ProcessInfo.processInfo.arguments.contains("-icfUITest") {
            icfHasCompletedOnboarding = true
            icfPrivacyAccepted = true
        }
    }

    func icfLoad() async throws {
        icfSnapshot = try await icfFeature.icfLoad()
    }

    func icfRefreshAfterChange(_ icfNext: ICFSnapshot) {
        icfSnapshot = icfNext
    }

    func icfSaveRecord(_ icfRecord: ICFRecord) async throws -> ICFSnapshot {
        let icfNext = try await icfFeature.icfChange(.icfSave(icfRecord))
        icfSnapshot = icfNext
        return icfNext
    }

    func icfDeleteRecord(_ icfID: UUID) async throws -> ICFSnapshot {
        let icfNext = try await icfFeature.icfChange(.icfDelete(icfID))
        icfSnapshot = icfNext
        return icfNext
    }

    var icfDrawings: [ICFRecord] {
        icfSnapshot.icfRecords
            .filter { $0.icfKind == "drawing" }
            .sorted { $0.icfCreatedAt > $1.icfCreatedAt }
    }

    func icfShowToast(_ icfText: String, icfIsError: Bool = false) {
        icfToast = ICFToast(icfText: icfText, icfIsError: icfIsError)
    }

    func icfPresentPaywall(icfAllowClose: Bool = true) {
        icfPaywall = ICFPaywallContext(icfAllowClose: icfAllowClose)
    }

    /// Returns true only when the operation is allowed to proceed. When the activity gate is on
    /// and the account is not a member, the paywall is presented and the original operation is
    /// abandoned; closing or cancelling the paywall never resumes it.
    func icfCheckMembershipGate() -> Bool {
        guard icfMembership.icfActivityGateEnabled else { return true }
        guard !icfMembership.icfIsVIP else { return true }
        icfPresentPaywall()
        return false
    }

    func icfRequirePhotoAccess() async -> Bool {
        await icfPermissions.icfEnsurePhotoRead()
    }

    func icfRefreshUnread() async {
        do {
            icfUnreadFeedback = try await icfFeedback.icfUnreadCount()
        } catch {
            // Keep the last value as the客服 document requires on failure.
        }
    }

    // MARK: - Drawing storage

    static var icfDrawingDirectory: URL? {
        guard let icfDocuments = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return nil }
        let icfURL = icfDocuments.appendingPathComponent("绘画作品", isDirectory: true)
        try? FileManager.default.createDirectory(at: icfURL, withIntermediateDirectories: true)
        return icfURL
    }

    func icfDrawingImageURL(for icfRecord: ICFRecord) -> URL? {
        guard let icfName = icfRecord.icfAttributes["imageFileName"],
              let icfDirectory = Self.icfDrawingDirectory else { return nil }
        return icfDirectory.appendingPathComponent(icfName)
    }

    func icfSaveDrawingImage(icfID: UUID, icfData: Data) throws -> String {
        guard let icfDirectory = Self.icfDrawingDirectory else {
            throw ICFAppError.icfService("作品存储不可用")
        }
        let icfName = "\(icfID.uuidString).jpg"
        try icfData.write(to: icfDirectory.appendingPathComponent(icfName), options: .atomic)
        return icfName
    }

    func icfDeleteDrawingImage(_ icfRecord: ICFRecord) {
        if let icfURL = icfDrawingImageURL(for: icfRecord) {
            try? FileManager.default.removeItem(at: icfURL)
        }
    }

    // MARK: - Saving

    func icfSaveImageToPhotoLibrary(_ icfImage: UIImage, icfLocation: CLLocation? = nil) async throws {
        guard await icfPermissions.icfEnsurePhotoAdd() else { throw ICFAppError.icfPermissionDenied }
        try await ICFAlbumStore.icfSaveToPhotoLibrary(icfImage: icfImage, icfLocation: icfLocation)
    }

    func icfCompleteOnboarding() {
        icfHasCompletedOnboarding = true
        icfDefaults.set(true, forKey: "icf.onboarding.completed")
    }

    func icfAcceptPrivacy() {
        icfPrivacyAccepted = true
        icfDefaults.set(true, forKey: "icf.privacy.accepted")
    }
}
