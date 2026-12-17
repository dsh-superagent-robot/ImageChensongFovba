// Architecture: MVIStateMachine
// Layer: Data
@preconcurrency import AVFoundation
import Foundation
import UIKit

@MainActor
final class ICFCameraService: NSObject, ObservableObject {
    @Published private(set) var icfIsReady = false
    @Published private(set) var icfIsSimulated = false
    @Published private(set) var icfIsRecording = false
    @Published private(set) var icfPosition: AVCaptureDevice.Position = .back
    @Published private(set) var icfZoomFactor: CGFloat = 1.0
    @Published private(set) var icfMaxZoom: CGFloat = 8.0
    @Published private(set) var icfMinZoom: CGFloat = 1.0

    let icfSession = AVCaptureSession()
    private let icfPhotoOutput = AVCapturePhotoOutput()
    private let icfMovieOutput = AVCaptureMovieFileOutput()
    private var icfVideoInput: AVCaptureDeviceInput?
    private var icfAudioInput: AVCaptureDeviceInput?
    private var icfConfigured = false
    private var icfPhotoDelegates: [Int64: ICFPhotoDelegate] = [:]
    private var icfMovieDelegate: ICFMovieDelegate?
    private var icfMovieURL: URL?
    private var icfObservers: [NSObjectProtocol] = []

    override init() {
        super.init()
        icfObservers.append(
            NotificationCenter.default.addObserver(
                forName: .AVCaptureSessionWasInterrupted,
                object: icfSession,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in
                    guard let self, self.icfIsRecording else { return }
                    self.icfStopRecordingSilently()
                }
            }
        )
    }

    deinit {
        for icfObserver in icfObservers {
            NotificationCenter.default.removeObserver(icfObserver)
        }
    }

    static func icfRequestCameraAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: return true
        case .notDetermined: return await AVCaptureDevice.requestAccess(for: .video)
        default: return false
        }
    }

    static func icfRequestMicrophoneAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: return true
        case .notDetermined: return await AVCaptureDevice.requestAccess(for: .audio)
        default: return false
        }
    }

    func icfConfigure(position: AVCaptureDevice.Position = .back) async -> Bool {
        if icfConfigured, icfPosition == position {
            return icfIsReady
        }
        let icfGranted = await Self.icfRequestCameraAccess()
        guard icfGranted else { return false }
        guard let icfDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position) else {
            icfIsSimulated = true
            icfIsReady = false
            return false
        }
        icfIsSimulated = false
        icfSession.beginConfiguration()
        icfSession.sessionPreset = .high
        if let icfExisting = icfVideoInput {
            icfSession.removeInput(icfExisting)
        }
        do {
            let icfInput = try AVCaptureDeviceInput(device: icfDevice)
            guard icfSession.canAddInput(icfInput) else { throw ICFAppError.icfService("无法添加相机输入") }
            icfSession.addInput(icfInput)
            icfVideoInput = icfInput
            icfPosition = position
        } catch {
            icfSession.commitConfiguration()
            icfIsSimulated = true
            return false
        }
        if !icfSession.outputs.contains(icfPhotoOutput), icfSession.canAddOutput(icfPhotoOutput) {
            icfSession.addOutput(icfPhotoOutput)
        }
        if !icfSession.outputs.contains(icfMovieOutput), icfSession.canAddOutput(icfMovieOutput) {
            icfSession.addOutput(icfMovieOutput)
        }
        if let icfAudioDevice = AVCaptureDevice.default(for: .audio),
           let icfAudio = try? AVCaptureDeviceInput(device: icfAudioDevice),
           icfSession.canAddInput(icfAudio) {
            icfSession.addInput(icfAudio)
            icfAudioInput = icfAudio
        }
        icfSession.commitConfiguration()
        icfConfigured = true
        icfApplyMirroring()
        icfReadZoomRange()
        if !icfSession.isRunning {
            icfSession.startRunning()
        }
        icfIsReady = icfSession.isRunning
        return icfIsReady
    }

    func icfStop() {
        if icfIsRecording {
            icfStopRecordingSilently()
        }
        if icfSession.isRunning {
            icfSession.stopRunning()
        }
        icfIsReady = false
    }

    func icfSwitchCamera() async {
        let icfTarget: AVCaptureDevice.Position = icfPosition == .back ? .front : .back
        let icfWasReady = icfIsReady
        if icfWasReady {
            icfSession.stopRunning()
            icfIsReady = false
        }
        _ = await icfConfigure(position: icfTarget)
    }

    func icfApplyMirroring(_ icfEnabled: Bool = true) {
        guard let icfConnection = icfPhotoOutput.connection(with: .video) else { return }
        if icfConnection.isVideoMirroringSupported {
            icfConnection.isVideoMirrored = icfPosition == .front && icfEnabled
        }
    }

    private func icfReadZoomRange() {
        guard let icfDevice = icfVideoInput?.device else { return }
        icfMinZoom = max(1.0, icfDevice.minAvailableVideoZoomFactor)
        icfMaxZoom = min(20.0, max(2.0, icfDevice.maxAvailableVideoZoomFactor))
        icfZoomFactor = icfDevice.videoZoomFactor
    }

    func icfSetZoom(_ icfFactor: CGFloat) {
        guard let icfDevice = icfVideoInput?.device else { return }
        let icfClamped = min(max(icfFactor, icfMinZoom), icfMaxZoom)
        do {
            try icfDevice.lockForConfiguration()
            icfDevice.videoZoomFactor = icfClamped
            icfDevice.unlockForConfiguration()
            icfZoomFactor = icfClamped
        } catch {
            return
        }
    }

    var icfCurrentDevice: AVCaptureDevice? { icfVideoInput?.device }

    func icfFocus(at icfPoint: CGPoint) {
        guard let icfDevice = icfVideoInput?.device else { return }
        let icfConverted = CGPoint(x: icfPoint.x.clamped(to: 0...1), y: icfPoint.y.clamped(to: 0...1))
        do {
            try icfDevice.lockForConfiguration()
            if icfDevice.isFocusPointOfInterestSupported {
                icfDevice.focusPointOfInterest = icfConverted
                if icfDevice.isFocusModeSupported(.continuousAutoFocus) {
                    icfDevice.focusMode = .continuousAutoFocus
                }
            }
            if icfDevice.isExposurePointOfInterestSupported {
                icfDevice.exposurePointOfInterest = icfConverted
                if icfDevice.isExposureModeSupported(.continuousAutoExposure) {
                    icfDevice.exposureMode = .continuousAutoExposure
                }
            }
            icfDevice.unlockForConfiguration()
        } catch {
            return
        }
    }

    func icfSetExposureBias(_ icfBias: Float) {
        guard let icfDevice = icfVideoInput?.device else { return }
        let icfClamped = max(icfDevice.minExposureTargetBias, min(icfDevice.maxExposureTargetBias, icfBias))
        do {
            try icfDevice.lockForConfiguration()
            icfDevice.setExposureTargetBias(icfClamped, completionHandler: nil)
            icfDevice.unlockForConfiguration()
        } catch {
            return
        }
    }

    func icfSetManualExposure(icfISO: Float, icfDuration: CMTime) {
        guard let icfDevice = icfVideoInput?.device else { return }
        do {
            try icfDevice.lockForConfiguration()
            if icfDevice.isExposureModeSupported(.custom) {
                let icfISOClamped = max(icfDevice.activeFormat.minISO, min(icfDevice.activeFormat.maxISO, icfISO))
                let icfDurationClamped = CMTimeMaximum(icfDevice.activeFormat.minExposureDuration,
                                                       CMTimeMinimum(icfDevice.activeFormat.maxExposureDuration, icfDuration))
                icfDevice.setExposureModeCustom(duration: icfDurationClamped, iso: icfISOClamped, completionHandler: nil)
            }
            icfDevice.unlockForConfiguration()
        } catch {
            return
        }
    }

    func icfResetExposure() {
        guard let icfDevice = icfVideoInput?.device else { return }
        do {
            try icfDevice.lockForConfiguration()
            if icfDevice.isExposureModeSupported(.continuousAutoExposure) {
                icfDevice.exposureMode = .continuousAutoExposure
            }
            if icfDevice.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
                icfDevice.whiteBalanceMode = .continuousAutoWhiteBalance
            }
            icfDevice.unlockForConfiguration()
        } catch {
            return
        }
    }

    func icfSetWhiteBalancePreset(_ icfPreset: Int) {
        guard let icfDevice = icfVideoInput?.device else { return }
        do {
            try icfDevice.lockForConfiguration()
            switch icfPreset {
            case 0:
                if icfDevice.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
                    icfDevice.whiteBalanceMode = .continuousAutoWhiteBalance
                }
            case 1:
                if icfDevice.isWhiteBalanceModeSupported(.locked) {
                    icfDevice.whiteBalanceMode = .locked
                }
            case 2:
                if icfDevice.isWhiteBalanceModeSupported(.locked) {
                    icfDevice.whiteBalanceMode = .locked
                    let icfGains = AVCaptureDevice.WhiteBalanceGains(redGain: 1.35, greenGain: 1.0, blueGain: 0.78)
                    let icfClamped = icfClampGains(icfGains, device: icfDevice)
                    icfDevice.setWhiteBalanceModeLocked(with: icfClamped, completionHandler: nil)
                }
            case 3:
                if icfDevice.isWhiteBalanceModeSupported(.locked) {
                    icfDevice.whiteBalanceMode = .locked
                }
            default: break
            }
            icfDevice.unlockForConfiguration()
        } catch {
            return
        }
    }

    func icfSetWhiteBalance(icfTemperature: CGFloat, icfTint: CGFloat) {
        guard let icfDevice = icfVideoInput?.device else { return }
        let icfNormalized = (icfTemperature - 3000) / 5000
        let icfTintNormalized = icfTint / 150
        let icfGains = AVCaptureDevice.WhiteBalanceGains(
            redGain: Float(1.0 + icfNormalized * 0.55),
            greenGain: 1.0,
            blueGain: Float(1.0 - icfNormalized * 0.45 + icfTintNormalized * 0.05)
        )
        do {
            try icfDevice.lockForConfiguration()
            if icfDevice.isWhiteBalanceModeSupported(.locked) {
                icfDevice.whiteBalanceMode = .locked
                icfDevice.setWhiteBalanceModeLocked(with: icfClampGains(icfGains, device: icfDevice), completionHandler: nil)
            }
            icfDevice.unlockForConfiguration()
        } catch {
            return
        }
    }

    private func icfClampGains(_ icfGains: AVCaptureDevice.WhiteBalanceGains, device: AVCaptureDevice) -> AVCaptureDevice.WhiteBalanceGains {
        let icfMax = device.maxWhiteBalanceGain
        return AVCaptureDevice.WhiteBalanceGains(
            redGain: min(max(1.0, icfGains.redGain), icfMax),
            greenGain: min(max(1.0, icfGains.greenGain), icfMax),
            blueGain: min(max(1.0, icfGains.blueGain), icfMax)
        )
    }

    func icfCapturePhoto(icfFlash: Bool, icfMirror: Bool) async throws -> UIImage {
        guard icfIsReady else { throw ICFAppError.icfService("当前设备没有可用相机") }
        icfApplyMirroring(icfMirror)
        let icfSettings: AVCapturePhotoSettings
        if icfPhotoOutput.availablePhotoCodecTypes.contains(.hevc) {
            icfSettings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.hevc])
        } else {
            icfSettings = AVCapturePhotoSettings()
        }
        if icfPhotoOutput.supportedFlashModes.contains(icfFlash ? .on : .off) {
            icfSettings.flashMode = icfFlash ? .on : .off
        }
        return try await withCheckedThrowingContinuation { icfContinuation in
            let icfDelegate = ICFPhotoDelegate(icfContinuation: icfContinuation)
            icfPhotoDelegates[icfSettings.uniqueID] = icfDelegate
            icfPhotoOutput.capturePhoto(with: icfSettings, delegate: icfDelegate)
        }
    }

    func icfStartRecording() throws -> URL {
        guard icfIsReady else { throw ICFAppError.icfService("当前设备没有可用相机") }
        guard !icfIsRecording else { throw ICFAppError.icfBusy }
        let icfURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("icf_video_\(UUID().uuidString).mov")
        let icfDelegate = ICFMovieDelegate()
        icfMovieDelegate = icfDelegate
        icfMovieURL = icfURL
        icfMovieOutput.startRecording(to: icfURL, recordingDelegate: icfDelegate)
        icfIsRecording = true
        return icfURL
    }

    func icfStopRecording() async throws -> URL {
        guard icfIsRecording, let icfDelegate = icfMovieDelegate, let icfURL = icfMovieURL else {
            throw ICFAppError.icfService("当前没有正在录制的视频")
        }
        icfMovieOutput.stopRecording()
        let icfResult = await icfDelegate.icfWaitForFinish()
        icfIsRecording = false
        icfMovieDelegate = nil
        icfMovieURL = nil
        switch icfResult {
        case .success:
            return icfURL
        case .failure(let icfError):
            throw icfError
        }
    }

    private func icfStopRecordingSilently() {
        guard icfIsRecording else { return }
        icfMovieOutput.stopRecording()
        icfIsRecording = false
    }

    func icfGenerateSimulatedPhoto() -> UIImage {
        ICFSimulatedScene.icfImage(size: CGSize(width: 1440, height: 1920), icfCameraName: "模拟取景")
    }
}

final class ICFPhotoDelegate: NSObject, AVCapturePhotoCaptureDelegate, @unchecked Sendable {
    private let icfContinuation: CheckedContinuation<UIImage, Error>

    init(icfContinuation: CheckedContinuation<UIImage, Error>) {
        self.icfContinuation = icfContinuation
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if let error {
            icfContinuation.resume(throwing: error)
            return
        }
        guard let icfData = photo.fileDataRepresentation(), let icfImage = UIImage(data: icfData) else {
            icfContinuation.resume(throwing: ICFAppError.icfInvalidImage)
            return
        }
        icfContinuation.resume(returning: icfImage)
    }
}

final class ICFMovieDelegate: NSObject, AVCaptureFileOutputRecordingDelegate, @unchecked Sendable {
    private var icfContinuation: CheckedContinuation<Result<Void, Error>, Never>?
    private var icfResult: Result<Void, Error>?

    func icfWaitForFinish() async -> Result<Void, Error> {
        await withCheckedContinuation { icfContinuation in
            if let icfResult {
                icfContinuation.resume(returning: icfResult)
            } else {
                self.icfContinuation = icfContinuation
            }
        }
    }

    func fileOutput(
        _ output: AVCaptureFileOutput,
        didFinishRecordingTo outputFileURL: URL,
        from connections: [AVCaptureConnection],
        error: Error?
    ) {
        let icfOutcome: Result<Void, Error>
        if let error {
            icfOutcome = .failure(error)
        } else {
            icfOutcome = .success(())
        }
        icfResult = icfOutcome
        icfContinuation?.resume(returning: icfOutcome)
        icfContinuation = nil
    }
}

enum ICFSimulatedScene {
    @MainActor
    static func icfImage(size: CGSize, icfCameraName: String) -> UIImage {
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = true
        let icfRenderer = UIGraphicsImageRenderer(size: size, format: icfFormat)
        return icfRenderer.image { icfContext in
            let icfGradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [
                    UIColor(red: 0.63, green: 0.54, blue: 0.44, alpha: 1).cgColor,
                    UIColor(red: 0.24, green: 0.25, blue: 0.24, alpha: 1).cgColor
                ] as CFArray,
                locations: [0, 1]
            )
            if let icfGradient {
                icfContext.cgContext.drawLinearGradient(
                    icfGradient,
                    start: CGPoint(x: 0, y: 0),
                    end: CGPoint(x: size.width, y: size.height),
                    options: []
                )
            }
            let icfWindow = CGRect(x: size.width * 0.12, y: size.height * 0.16, width: size.width * 0.34, height: size.height * 0.4)
            UIColor(white: 0.93, alpha: 0.85).setFill()
            icfContext.fill(icfWindow)
            UIColor(white: 0.22, alpha: 0.7).setStroke()
            let icfFrame = UIBezierPath(rect: icfWindow)
            icfFrame.lineWidth = 8
            icfFrame.stroke()
            let icfTable = CGRect(x: 0, y: size.height * 0.67, width: size.width, height: size.height * 0.33)
            UIColor(red: 0.35, green: 0.29, blue: 0.23, alpha: 0.9).setFill()
            icfContext.fill(icfTable)
            let icfPlant = UIBezierPath()
            icfPlant.move(to: CGPoint(x: size.width * 0.72, y: size.height * 0.8))
            icfPlant.addQuadCurve(to: CGPoint(x: size.width * 0.86, y: size.height * 0.46), controlPoint: CGPoint(x: size.width * 0.67, y: size.height * 0.6))
            UIColor(red: 0.21, green: 0.35, blue: 0.25, alpha: 0.9).setStroke()
            icfPlant.lineWidth = 18
            icfPlant.stroke()
            let icfVase = CGRect(x: size.width * 0.67, y: size.height * 0.78, width: size.width * 0.13, height: size.height * 0.13)
            UIColor(red: 0.73, green: 0.55, blue: 0.4, alpha: 1).setFill()
            icfContext.cgContext.fillEllipse(in: icfVase)
            let icfTitleAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: size.width * 0.04, weight: .semibold),
                .foregroundColor: UIColor.white.withAlphaComponent(0.8)
            ]
            icfCameraName.draw(at: CGPoint(x: size.width * 0.05, y: size.height * 0.91), withAttributes: icfTitleAttributes)
        }
    }
}

extension Comparable {
    func clamped(to icfRange: ClosedRange<Self>) -> Self {
        min(max(self, icfRange.lowerBound), icfRange.upperBound)
    }
}
