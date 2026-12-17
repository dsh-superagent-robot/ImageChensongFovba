// Architecture: MVIStateMachine
// Layer: Application
@preconcurrency import AVFoundation
@preconcurrency import CoreLocation
@preconcurrency import Photos
import Foundation
import UIKit

enum ICFPermissionKind: String, Identifiable, Sendable {
    case icfPhoto
    case icfCamera
    case icfMicrophone

    var id: String { rawValue }

    var icfTitle: String {
        switch self {
        case .icfPhoto: "前往开启相册权限?"
        case .icfCamera: "前往开启相机权限？"
        case .icfMicrophone: "前往开启麦克风权限？"
        }
    }

    var icfMessage: String {
        switch self {
        case .icfPhoto: "开启相册权限，才可以存储或者读取相册图片哦"
        case .icfCamera: "开启相机权限，才可以拍摄照片和视频哦"
        case .icfMicrophone: "开启麦克风权限，才可以拍摄有声视频哦"
        }
    }
}

@MainActor
final class ICFPermissionService: ObservableObject {
    @Published var icfDeniedKind: ICFPermissionKind?

    func icfPhotoReadGranted() -> Bool {
        let icfStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        return icfStatus == .authorized || icfStatus == .limited
    }

    func icfEnsurePhotoRead() async -> Bool {
        let icfStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        switch icfStatus {
        case .authorized, .limited:
            return true
        case .notDetermined:
            let icfNew = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            if icfNew == .authorized || icfNew == .limited {
                return true
            }
            icfDeniedKind = .icfPhoto
            return false
        default:
            icfDeniedKind = .icfPhoto
            return false
        }
    }

    func icfEnsurePhotoAdd() async -> Bool {
        let icfStatus = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        switch icfStatus {
        case .authorized, .limited:
            return true
        case .notDetermined:
            let icfNew = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            if icfNew == .authorized || icfNew == .limited {
                return true
            }
            icfDeniedKind = .icfPhoto
            return false
        default:
            icfDeniedKind = .icfPhoto
            return false
        }
    }

    func icfEnsureCamera() async -> Bool {
        let icfStatus = AVCaptureDevice.authorizationStatus(for: .video)
        switch icfStatus {
        case .authorized:
            return true
        case .notDetermined:
            let icfGranted = await AVCaptureDevice.requestAccess(for: .video)
            if icfGranted { return true }
            icfDeniedKind = .icfCamera
            return false
        default:
            icfDeniedKind = .icfCamera
            return false
        }
    }

    func icfEnsureMicrophone() async -> Bool {
        let icfStatus = AVCaptureDevice.authorizationStatus(for: .audio)
        switch icfStatus {
        case .authorized:
            return true
        case .notDetermined:
            let icfGranted = await AVCaptureDevice.requestAccess(for: .audio)
            if icfGranted { return true }
            icfDeniedKind = .icfMicrophone
            return false
        default:
            icfDeniedKind = .icfMicrophone
            return false
        }
    }

    func icfOpenSettings() {
        guard let icfURL = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(icfURL)
    }
}

@MainActor
final class ICFLocationService: NSObject, ObservableObject, @preconcurrency CLLocationManagerDelegate {
    @Published private(set) var icfAuthorization: CLAuthorizationStatus
    @Published private(set) var icfLocation: CLLocation?
    @Published private(set) var icfIsRequesting = false

    private let icfManager = CLLocationManager()
    private var icfContinuations: [CheckedContinuation<CLLocation?, Never>] = []

    override init() {
        icfAuthorization = icfManager.authorizationStatus
        super.init()
        icfManager.delegate = self
        icfManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func icfRequestLocation() async -> CLLocation? {
        switch icfManager.authorizationStatus {
        case .notDetermined:
            icfIsRequesting = true
            icfManager.requestWhenInUseAuthorization()
            return await withCheckedContinuation { icfContinuation in
                icfContinuations.append(icfContinuation)
            }
        case .authorizedWhenInUse, .authorizedAlways:
            icfIsRequesting = true
            icfManager.requestLocation()
            return await withCheckedContinuation { icfContinuation in
                icfContinuations.append(icfContinuation)
            }
        default:
            return nil
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        icfAuthorization = manager.authorizationStatus
        if manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways {
            manager.requestLocation()
        } else if manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted {
            icfIsRequesting = false
            icfResumeAll(with: nil)
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        icfLocation = locations.last
        icfIsRequesting = false
        icfResumeAll(with: locations.last)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        icfIsRequesting = false
        icfResumeAll(with: nil)
    }

    private func icfResumeAll(with icfLocation: CLLocation?) {
        let icfPending = icfContinuations
        icfContinuations = []
        for icfContinuation in icfPending {
            icfContinuation.resume(returning: icfLocation)
        }
    }
}
