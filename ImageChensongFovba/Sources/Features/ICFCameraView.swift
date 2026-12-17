// Architecture: MVIStateMachine
// Layer: Presentation
@preconcurrency import AVFoundation
import CoreLocation
import SwiftUI
import UIKit

enum ICFCaptureMode: Int, CaseIterable, Identifiable {
    case icfPhoto = 0
    case icfVideo = 1
    case icfGIF = 2

    var id: Int { rawValue }

    var icfTitle: String {
        switch self {
        case .icfPhoto: "照片"
        case .icfVideo: "视频"
        case .icfGIF: "表情包"
        }
    }
}

enum ICFManualPanel: String, Identifiable {
    case icfZoom
    case icfWhiteBalance
    case icfExposure
    var id: String { rawValue }
}

struct ICFCameraView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @StateObject private var icfCamera = ICFCameraService()

    @State private var icfMode: ICFCaptureMode = .icfPhoto
    @State private var icfManualPanel: ICFManualPanel?
    @State private var icfFlash = false
    @State private var icfTapCapture = false
    @State private var icfCountdownSeconds: Int? = nil
    @State private var icfCountdownRemaining: Int?
    @State private var icfShowCountdownPanel = false
    @State private var icfShowBeauty = false
    @State private var icfShowMore = false
    @State private var icfShowSettings = false
    @State private var icfShowStore = false
    @State private var icfShowAlbum = false
    @State private var icfShowClassicSettings = false
    @State private var icfPermissionDenied = false
    @State private var icfFocusPoint = CGPoint(x: 0.5, y: 0.5)
    @State private var icfFocusVisible = false
    @State private var icfBeauty = ICFBeautyPersistence.icfLoad()
    @State private var icfCapturedPhoto: ICFCapturedPhoto?
    @State private var icfCapturedVideo: ICFCapturedVideo?
    @State private var icfCapturedGIF: ICFCapturedGIF?
    @State private var icfSimulatedPreview: UIImage?
    @State private var icfRecordingStartedAt: Date?
    @State private var icfRecordingElapsed = 0
    @State private var icfRecordingTimer: Timer?
    @State private var icfIsCapturing = false
    @State private var icfTimerTask: Task<Void, Never>?
    @State private var icfTipTask: Task<Void, Never>?
    @State private var icfTopTip: String?
    @State private var icfGIFPressed = false
    @State private var icfDoubleExposure = false
    @State private var icfFirstExposure: UIImage?
    @State private var icfClassicZoom = 1

    private var icfCameraPreset: ICFCameraPreset {
        ICFCameraCatalog.icfCamera(icfEnv.icfSettings.icfSelectedCameraID)
    }

    private var icfRatio: CGFloat {
        icfEnv.icfCameraConfig.icfRatio(for: icfCameraPreset)
    }

    private var icfVirtualSettings: ICFVirtualCameraSettings {
        icfEnv.icfSettings.icfVirtual
    }

    private var icfIsVirtual: Bool {
        icfCameraPreset.icfKind == .icfVirtual
    }

    var body: some View {
        GeometryReader { icfProxy in
            let icfTop = icfProxy.safeAreaInsets.top
            ZStack {
                Color.black.ignoresSafeArea()
                icfViewfinder(icfSize: icfProxy.size)
                icfOverlays(icfSize: icfProxy.size, icfTop: icfTop)
                if icfPermissionDenied {
                    icfPermissionCover
                }
            }
            .frame(width: icfProxy.size.width, height: icfProxy.size.height)
        }
        .background(Color.black)
        .ignoresSafeArea(edges: .top)
        .onAppear {
            icfEnv.icfHidesTabBar = false
            icfPrepare()
        }
        .onChange(of: icfBeauty) { icfNewValue in
            ICFBeautyPersistence.icfSave(icfNewValue)
        }
        .onDisappear {
            icfTimerTask?.cancel()
            icfTipTask?.cancel()
            icfRecordingTimer?.invalidate()
            icfEnv.icfHidesTabBar = false
            icfCamera.icfStop()
        }
        .fullScreenCover(isPresented: $icfShowStore) {
            ICFCameraStorePage()
                .environmentObject(icfEnv)
        }
        .fullScreenCover(isPresented: $icfShowSettings) {
            ICFVirtualDetailSettingsView()
                .environmentObject(icfEnv)
        }
        .sheet(isPresented: $icfShowClassicSettings) {
            ICFClassicSettingsSheet(icfShowStore: $icfShowStore)
                .environmentObject(icfEnv)
        }
        .sheet(isPresented: $icfShowAlbum) {
            ICFAlbumGalleryView()
                .environmentObject(icfEnv)
        }
        .fullScreenCover(item: $icfCapturedPhoto) { icfResult in
            ICFPhotoResultView(icfPhoto: icfResult.icfImage)
                .environmentObject(icfEnv)
        }
        .fullScreenCover(item: $icfCapturedVideo) { icfResult in
            ICFVideoResultView(icfVideoURL: icfResult.icfURL)
                .environmentObject(icfEnv)
        }
        .fullScreenCover(item: $icfCapturedGIF) { icfResult in
            ICFGIFResultView(icfVideoURL: icfResult.icfURL, icfInitialGIF: icfResult.icfInitialGIF)
                .environmentObject(icfEnv)
        }
    }

    private func icfViewfinder(icfSize: CGSize) -> some View {
        ZStack {
            if icfCamera.icfIsReady {
                ICFCameraPreviewView(icfSession: icfCamera.icfSession, icfMirrored: icfCamera.icfPosition == .front && icfVirtualSettings.icfFrontMirror)
                    .ignoresSafeArea()
            } else if let icfSimulatedPreview {
                Image(uiImage: icfSimulatedPreview)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: icfSize.width, height: icfSize.height)
                    .clipped()
                    .ignoresSafeArea()
                    .overlay(alignment: .topLeading) {
                        Text("模拟取景")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.white.opacity(0.5))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.black.opacity(0.35))
                            .clipShape(Capsule())
                            .padding(.leading, 14)
                            .padding(.top, 52)
                    }
            } else {
                LinearGradient(colors: [Color(icfHex: 0x3D3730), Color(icfHex: 0x12110F)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            }
            LinearGradient(
                colors: icfCameraPreset.icfColors.map { Color(icfHex: $0) },
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .opacity(0.14)
            .blendMode(.overlay)
            .allowsHitTesting(false)
            if icfVirtualSettings.icfGuides {
                ICFGridOverlay()
            }
            if icfVirtualSettings.icfHorizon {
                ICFHorizonOverlay()
            }
            if icfFocusVisible {
                ICFocusReticle()
                    .position(x: icfFocusPoint.x * icfSize.width, y: icfFocusPoint.y * icfSize.height)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { icfLocation in
            if icfTapCapture {
                icfShutter()
            } else {
                icfFocus(at: icfLocation, icfSize: icfSize)
            }
        }
        .gesture(
            MagnificationGesture()
                .onChanged { icfValue in
                    let icfTarget = max(1, min(icfCamera.icfMaxZoom, icfCamera.icfZoomFactor * icfValue))
                    icfCamera.icfSetZoom(icfTarget)
                }
                .onEnded { _ in
                    if icfManualPanel == .icfZoom {
                        icfManualPanel = nil
                    }
                }
        )
    }

    private func icfOverlays(icfSize: CGSize, icfTop: CGFloat) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Button {
                            icfShowStore = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: icfCameraPreset.icfSymbol)
                                    .font(.system(size: 13, weight: .semibold))
                                Text(icfCameraPreset.icfName)
                                    .font(.system(size: 12, weight: .semibold))
                                    .lineLimit(1)
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 8, weight: .bold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .frame(height: 32)
                            .background(Color.black.opacity(0.42))
                            .clipShape(Capsule())
                        }
                        if icfIsVirtual {
                            Text(icfRecordingElapsed > 0 || icfCamera.icfIsRecording ? icfTimeString(icfRecordingElapsed) : "00:00")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 75, height: 30)
                                .background(ICFColors.icfRed)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                    if icfCountdownRemaining == nil && !icfCamera.icfIsRecording {
                        HStack(spacing: 6) {
                            icfTopChip(icfSymbol: icfFlash ? "bolt.fill" : "bolt.slash", icfActive: icfFlash) {
                                icfFlash.toggle()
                            }
                            icfTopChip(icfSymbol: "aspectratio", icfActive: false) {
                                icfCycleRatio()
                            }
                            icfTopChip(icfSymbol: "timer", icfActive: icfCountdownSeconds != nil) {
                                if icfCameraPreset.icfKind == .icfClassic {
                                    icfCycleClassicDelay()
                                } else {
                                    icfShowCountdownPanel = true
                                }
                            }
                            icfTopChip(icfSymbol: "hand.tap", icfActive: icfTapCapture) {
                                icfTapCapture.toggle()
                            }
                            if icfIsVirtual {
                                icfTopChip(icfSymbol: "square.on.square", icfActive: icfDoubleExposure) {
                                    icfDoubleExposure.toggle()
                                    if !icfDoubleExposure { icfFirstExposure = nil }
                                    icfShowTip(icfDoubleExposure ? "双重曝光：请拍摄 2 张照片" : "已关闭双重曝光")
                                }
                            }
                        }
                    }
                }
                Spacer()
                VStack(spacing: 8) {
                    Button {
                        icfCycleCameraKind()
                    } label: {
                        Image(systemName: "arrow.triangle.2.circlepath.camera")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Color.black.opacity(0.35))
                            .clipShape(Circle())
                    }
                    Button {
                        icfShowBeauty = true
                    } label: {
                        Image(systemName: "face.smiling")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Color.black.opacity(0.35))
                            .clipShape(Circle())
                    }
                }
            }
            .padding(.top, icfTop + 6)
            .padding(.horizontal, 14)
            .opacity(icfCamera.icfIsRecording ? 0 : 1)

            Spacer()

            if let icfTopTip {
                Text(icfTopTip)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.55))
                    .clipShape(Capsule())
                    .padding(.bottom, 10)
                    .shadow(color: .black.opacity(0.6), radius: 1, x: 0, y: 1)
            }

            if icfManualPanel != nil {
                icfManualPanelView
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if icfCountdownRemaining == nil && !icfCamera.icfIsRecording {
                icfManualBar
            }

            if icfCountdownRemaining == nil {
                icfModePicker
            }

            icfBottomBar
                .opacity(icfCamera.icfIsRecording ? 0 : 1)
                .padding(.bottom, 8)
        }
        .animation(.easeInOut(duration: 0.2), value: icfManualPanel)
        .overlay(alignment: .center) {
            if let icfCountdownRemaining {
                Text("\(icfCountdownRemaining)")
                    .font(.system(size: 92, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.5), radius: 12)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .overlay(alignment: .bottom) {
            if icfShowMore {
                if icfIsVirtual {
                    ICFVirtualMorePanel(
                        icfShowSettings: $icfShowSettings,
                        icfOnDismiss: { icfShowMore = false }
                    )
                    .environmentObject(icfEnv)
                } else {
                    ICFClassicMorePanel(icfOnDismiss: { icfShowMore = false }, icfShowSettings: { icfShowClassicSettings = true })
                        .environmentObject(icfEnv)
                }
            }
        }
        .sheet(isPresented: $icfShowCountdownPanel) {
            ICFCountdownSheet(icfSeconds: $icfCountdownSeconds)
                .presentationDetents([.height(250)])
        }
        .sheet(isPresented: $icfShowBeauty) {
            ICFBeautyPanel(icfState: $icfBeauty, icfOnClose: { icfShowBeauty = false })
        }
    }

    private var icfManualBar: some View {
        HStack(spacing: 18) {
            if !icfCameraPreset.icfCapability.icfDisableExposure {
                icfManualButton(icfSymbol: "sun.max.fill", icfTitle: "EV", icfPanel: .icfExposure)
            }
            if !icfCameraPreset.icfCapability.icfDisableZoom {
                icfManualButton(icfSymbol: "camera.metering.center.weighted", icfTitle: String(format: "%.1fx", icfCamera.icfZoomFactor), icfPanel: .icfZoom)
            }
            if !icfCameraPreset.icfCapability.icfDisableWhiteBalance {
                icfManualButton(icfSymbol: "thermometer.medium", icfTitle: "WB", icfPanel: .icfWhiteBalance)
            }
        }
        .padding(.bottom, 10)
    }

    private func icfManualButton(icfSymbol: String, icfTitle: String, icfPanel: ICFManualPanel) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                icfManualPanel = icfManualPanel == icfPanel ? nil : icfPanel
            }
        } label: {
            VStack(spacing: 1) {
                Image(systemName: icfSymbol)
                    .font(.system(size: 12, weight: .semibold))
                Text(icfTitle)
                    .font(.system(size: 9, weight: .semibold))
            }
            .foregroundStyle(icfManualPanel == icfPanel ? .black : .white)
            .frame(width: 34, height: 34)
            .background(icfManualPanel == icfPanel ? Color.white : Color.black.opacity(0.4))
            .clipShape(Circle())
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }

    private var icfModePicker: some View {
        HStack(spacing: 26) {
            ForEach(ICFCaptureMode.allCases) { icfCaptureMode in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        icfMode = icfCaptureMode
                    }
                } label: {
                    VStack(spacing: 2) {
                        if icfMode == icfCaptureMode {
                            Image(systemName: "arrowtriangle.down.fill")
                                .font(.system(size: 7))
                                .foregroundStyle(ICFColors.icfOrange)
                        } else {
                            Color.clear.frame(height: 7)
                        }
                        Text(icfCaptureMode.icfTitle)
                            .font(.system(size: 12, weight: icfMode == icfCaptureMode ? .bold : .medium))
                            .foregroundStyle(icfMode == icfCaptureMode ? ICFColors.icfOrange : .white.opacity(0.6))
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.bottom, 16)
    }

    private var icfBottomBar: some View {
        HStack {
            Button {
                icfShowAlbum = true
            } label: {
                Group {
                    if let icfThumb = icfEnv.icfAlbum.icfLatestThumbnail {
                        Image(uiImage: icfThumb)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } else {
                        Image(systemName: "photo.on.rectangle")
                            .font(.system(size: 18))
                            .foregroundStyle(.white.opacity(0.8))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
                .frame(width: 48, height: 48)
                .background(Color.white.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color.white.opacity(0.35), lineWidth: 1)
                }
            }
            .padding(.leading, 20)
            Spacer()
            icfShutterButton
            Spacer()
            VStack(spacing: 12) {
                Button {
                    icfShowMore = true
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(Color.black.opacity(0.35))
                        .clipShape(Circle())
                }
                Button {
                    icfShowStore = true
                } label: {
                    Image(systemName: "camera.on.rectangle")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(Color.black.opacity(0.35))
                        .clipShape(Circle())
                }
            }
            .padding(.trailing, 20)
        }
        .padding(.bottom, 6)
    }

    private var icfShutterButton: some View {
        ZStack {
            Circle()
                .stroke(Color.white, lineWidth: 2)
                .frame(width: 70, height: 70)
            Circle()
                .fill(icfIsVirtual ? ICFColors.icfRed : .white)
                .frame(width: 62, height: 62)
                .overlay {
                    if icfCamera.icfIsRecording {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(icfIsVirtual ? .white : ICFColors.icfRed)
                            .frame(width: 22, height: 22)
                    }
                }
                .contentShape(Circle())
                .onTapGesture {
                    if icfMode == .icfGIF {
                        if !icfGIFPressed { icfShowTip("长按录制表情包哦") }
                    } else {
                        icfShutter()
                    }
                }
                .onLongPressGesture(minimumDuration: 0.25, maximumDistance: 40, pressing: { icfPressing in
                    guard icfMode == .icfGIF else { return }
                    if icfPressing {
                        icfBeginGIFRecording()
                    } else {
                        icfEndGIFRecording()
                    }
                }, perform: {})
                .accessibilityLabel(icfMode == .icfGIF ? "长按录制表情包" : (icfCamera.icfIsRecording ? "停止录制" : "快门"))
                .accessibilityIdentifier("camera.shutter")
                .accessibilityAddTraits(.isButton)
        }
    }

    private var icfManualPanelView: some View {
        Group {
            switch icfManualPanel {
            case .icfZoom:
                ICFZoomPanel(
                    icfZoomFactor: icfCamera.icfZoomFactor,
                    icfOnSelect: { icfValue in
                        icfCamera.icfSetZoom(icfValue)
                        icfManualPanel = nil
                    }
                )
            case .icfWhiteBalance:
                ICFWhiteBalancePanel(icfIsToneAdjustable: icfIsVirtual)
            case .icfExposure:
                ICFExposurePanel(icfCamera: icfCamera, icfAllowsManual: icfCameraPreset.icfCapability.icfSupportsManualExposure)
            case .none:
                EmptyView()
            }
        }
    }

    private var icfPermissionCover: some View {
        ZStack {
            Color.black.opacity(0.94).ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer()
                Text("无法访问相机\n请在“设置-隐私”中允许访问")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineSpacing(5)
                    .offset(y: -40)
                Spacer()
                Button {
                    icfEnv.icfPermissions.icfOpenSettings()
                } label: {
                    Text("去设置")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 140, height: 40)
                        .background(Color.white)
                        .clipShape(Capsule())
                }
                .offset(y: -90)
                Spacer()
            }
        }
    }

    private func icfTopChip(icfSymbol: String, icfActive: Bool, icfAction: @escaping () -> Void) -> some View {
        Button(action: icfAction) {
            Image(systemName: icfSymbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(icfActive ? ICFColors.icfOrange : .white)
                .frame(width: 32, height: 30)
                .background(Color.black.opacity(0.42))
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func icfPrepare() {
        icfSimulatedPreview = ICFSimulatedScene.icfImage(size: CGSize(width: 1080, height: 1440), icfCameraName: icfCameraPreset.icfName)
        Task {
            let icfGranted = await ICFCameraService.icfRequestCameraAccess()
            if icfGranted {
                _ = await icfCamera.icfConfigure(position: .back)
                icfPermissionDenied = false
            } else {
                icfPermissionDenied = true
            }
        }
    }

    private func icfCycleClassicDelay() {
        let icfDelay = icfEnv.icfSettings.icfClassic.icfDelaySeconds
        let icfNext: Int
        switch icfDelay {
        case 0: icfNext = 3
        case 3: icfNext = 7
        default: icfNext = 0
        }
        icfEnv.icfSettings.icfUpdateClassic { $0.icfDelaySeconds = icfNext }
        icfCountdownSeconds = icfNext == 0 ? nil : icfNext
        icfShowTip(icfNext == 0 ? "延迟拍摄已关闭" : "延迟拍摄 \(icfNext) 秒")
    }

    private func icfCycleRatio() {
        let icfOptions: [(String, CGFloat)] = [("1:1", 1.0), ("4:3", 0.75), ("16:9", 0.5625)]
        guard let icfRatioSegment = icfCameraPreset.icfSegments.first(where: { $0.icfKind == 2 }) else {
            return
        }
        let icfCurrent = icfEnv.icfCameraConfig.icfSelection(icfCameraID: icfCameraPreset.id, icfSegment: icfRatioSegment)
        let icfCurrentIndex = icfRatioSegment.icfOptions.firstIndex(where: { $0.icfValue == icfCurrent }) ?? 0
        let icfNext = icfRatioSegment.icfOptions[(icfCurrentIndex + 1) % icfRatioSegment.icfOptions.count]
        icfEnv.icfCameraConfig.icfSelect(icfCameraID: icfCameraPreset.id, icfSegment: icfRatioSegment, icfValue: icfNext.icfValue)
        _ = icfOptions
    }

    private func icfCycleCameraKind() {
        let icfAll = ICFCameraCatalog.icfAll
        let icfCurrentIndex = icfAll.firstIndex(where: { $0.id == icfCameraPreset.id }) ?? 0
        let icfNext = icfAll[(icfCurrentIndex + 1) % icfAll.count]
        icfEnv.icfSettings.icfSelectCamera(icfNext.id)
        icfSimulatedPreview = ICFSimulatedScene.icfImage(size: CGSize(width: 1080, height: 1440), icfCameraName: icfNext.icfName)
        NotificationCenter.default.post(name: .icfCameraSelectionChanged, object: nil)
    }

    private func icfFocus(at icfPoint: CGPoint, icfSize: CGSize) {
        guard !icfCameraPreset.icfCapability.icfDisableFocus else {
            icfShowTip("这台相机不支持屏幕点击操作")
            return
        }
        icfFocusPoint = icfPoint
        withAnimation(.easeOut(duration: 0.18)) {
            icfFocusVisible = true
        }
        let icfNormalized = CGPoint(
            x: icfPoint.x / max(icfSize.width, 1),
            y: 1 - icfPoint.y / max(icfSize.height, 1)
        )
        icfCamera.icfFocus(at: icfNormalized)
        Task {
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            withAnimation(.easeOut(duration: 0.2)) { icfFocusVisible = false }
        }
    }

    private func icfShowTip(_ icfText: String) {
        icfTipTask?.cancel()
        withAnimation { icfTopTip = icfText }
        icfTipTask = Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            if !Task.isCancelled {
                withAnimation { icfTopTip = nil }
            }
        }
    }

    private func icfShutter() {
        guard !icfIsCapturing else { return }
        if icfMode == .icfVideo {
            if icfCamera.icfIsRecording {
                Task { await icfStopVideo() }
            } else {
                icfStartVideo()
            }
            return
        }
        if let icfSeconds = icfCountdownSeconds, icfSeconds > 0 {
            icfRunCountdown(icfSeconds)
        } else {
            Task { await icfCapturePhoto() }
        }
    }

    private func icfRunCountdown(_ icfSeconds: Int) {
        icfTimerTask?.cancel()
        icfTimerTask = Task {
            for icfRemaining in stride(from: icfSeconds, through: 1, by: -1) {
                if Task.isCancelled { return }
                withAnimation { icfCountdownRemaining = icfRemaining }
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
            icfCountdownRemaining = nil
            await icfCapturePhoto()
        }
    }

    private func icfCapturePhoto() async {
        guard !icfIsCapturing else { return }
        icfIsCapturing = true
        defer { icfIsCapturing = false }
        do {
            if icfVirtualSettings.icfShutterVibration {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }
            let icfRaw: UIImage
            if icfCamera.icfIsReady {
                icfRaw = try await icfCamera.icfCapturePhoto(icfFlash: icfFlash, icfMirror: !icfVirtualSettings.icfFrontMirror ? false : true)
            } else if icfPermissionDenied {
                return
            } else {
                icfRaw = icfCamera.icfGenerateSimulatedPhoto()
            }
            let icfCropped = ICFImageEngine.icfCenterCrop(icfRaw, icfRatio: icfRatio)
            let icfOptions = ICFCameraRenderOptions(
                icfRatio: icfRatio,
                icfBorderIndex: icfEnv.icfCameraConfig.icfBorderIndex(for: icfCameraPreset),
                icfBackground: icfEnv.icfCameraConfig.icfBackground(for: icfCameraPreset),
                icfColorConfiguration: icfEnv.icfCameraConfig.icfColorConfiguration(for: icfCameraPreset),
                icfWatermarkFont: icfEnv.icfCameraConfig.icfWatermarkFont(for: icfCameraPreset),
                icfDate: Date(),
                icfWatermarkFormat: icfVirtualSettings.icfWatermarkFormat,
                icfIsVideo: false
            )
            var icfFinished = ICFCameraRenderer.icfRender(icfImage: icfCropped, icfCamera: icfCameraPreset, icfOptions: icfOptions)
            if icfBeauty.icfHasAnyEffect {
                icfFinished = ICFImageEngine.icfApplyBeauty(icfFinished, icfBeauty)
            }
            if icfDoubleExposure {
                if let icfFirst = icfFirstExposure {
                    icfFinished = ICFImageEngine.icfBlend(icfFirst, icfFinished)
                    icfFirstExposure = nil
                } else {
                    icfFirstExposure = icfFinished
                    icfShowTip("已拍摄第 1 张，请继续拍摄第 2 张")
                    return
                }
            }
            _ = try? icfEnv.icfAlbum.icfAddImage(icfFinished, icfCameraID: icfCameraPreset.id)
            let icfShouldAutoSave = icfIsVirtual ? icfVirtualSettings.icfExportAlbum : icfEnv.icfSettings.icfClassic.icfAutoSave
            if icfShouldAutoSave {
                guard icfEnv.icfCheckMembershipGate() else { return }
                if await icfEnv.icfPermissions.icfEnsurePhotoAdd() {
                    let icfLocation = await icfResolveLocation()
                    do {
                        try await ICFAlbumStore.icfSaveToPhotoLibrary(icfImage: icfFinished, icfLocation: icfLocation)
                        icfEnv.icfShowToast("已保存到相册")
                    } catch {
                        icfEnv.icfShowToast(error.localizedDescription, icfIsError: true)
                    }
                }
            } else {
                icfCapturedPhoto = ICFCapturedPhoto(icfImage: icfFinished)
            }
        } catch {
            icfEnv.icfShowToast(error.localizedDescription, icfIsError: true)
        }
    }

    private func icfResolveLocation() async -> CLLocation? {
        guard icfVirtualSettings.icfSaveLocation else { return nil }
        return await icfEnv.icfLocation.icfRequestLocation()
    }

    private func icfStartVideo() {
        do {
            _ = try icfCamera.icfStartRecording()
            icfRecordingStartedAt = Date()
            icfRecordingElapsed = 0
            icfEnv.icfHidesTabBar = true
            icfRecordingTimer?.invalidate()
            icfRecordingTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                Task { @MainActor in
                    if let icfStart = icfRecordingStartedAt {
                        icfRecordingElapsed = Int(Date().timeIntervalSince(icfStart))
                    }
                }
            }
        } catch {
            icfEnv.icfShowToast(error.localizedDescription, icfIsError: true)
        }
    }

    private func icfStopVideo() async {
        do {
            let icfURL = try await icfCamera.icfStopRecording()
            icfRecordingTimer?.invalidate()
            icfRecordingTimer = nil
            icfEnv.icfHidesTabBar = false
            _ = try? icfEnv.icfAlbum.icfAddVideo(icfURL, icfCameraID: icfCameraPreset.id, icfThumbnail: nil)
            icfCapturedVideo = ICFCapturedVideo(icfURL: icfURL)
            icfRecordingElapsed = 0
        } catch {
            icfEnv.icfHidesTabBar = false
            icfEnv.icfShowToast(error.localizedDescription, icfIsError: true)
        }
    }

    private func icfBeginGIFRecording() {
        guard icfMode == .icfGIF, !icfGIFPressed else { return }
        icfGIFPressed = true
        if icfCamera.icfIsReady {
            icfStartVideo()
        } else {
            icfShowTip("长按录制表情包哦")
            _ = icfCamera
        }
    }

    private func icfEndGIFRecording() {
        guard icfMode == .icfGIF, icfGIFPressed else { return }
        icfGIFPressed = false
        Task {
            if icfCamera.icfIsRecording {
                guard let icfURL = try? await icfCamera.icfStopRecording() else { return }
                icfEnv.icfHidesTabBar = false
                icfRecordingTimer?.invalidate()
                icfRecordingTimer = nil
                _ = try? icfEnv.icfAlbum.icfAddVideo(icfURL, icfCameraID: icfCameraPreset.id, icfThumbnail: nil)
                icfCapturedGIF = ICFCapturedGIF(icfURL: icfURL, icfInitialGIF: nil)
            } else {
                let icfData = ICFGIFMaker.icfMakeSimulatedGIF()
                icfCapturedGIF = ICFCapturedGIF(icfURL: nil, icfInitialGIF: icfData)
            }
        }
    }

    private func icfTimeString(_ icfSeconds: Int) -> String {
        String(format: "%02d:%02d", icfSeconds / 60, icfSeconds % 60)
    }
}

struct ICFCapturedPhoto: Identifiable {
    let id = UUID()
    let icfImage: UIImage
}

struct ICFCapturedVideo: Identifiable {
    let id = UUID()
    let icfURL: URL
}

struct ICFCapturedGIF: Identifiable {
    let id = UUID()
    let icfURL: URL?
    let icfInitialGIF: Data?
}

struct ICFCameraPreviewView: UIViewRepresentable {
    let icfSession: AVCaptureSession
    let icfMirrored: Bool

    func makeUIView(context: Context) -> ICFPreviewUIView {
        let icfView = ICFPreviewUIView()
        icfView.icfConfigure(icfSession: icfSession, icfMirrored: icfMirrored)
        return icfView
    }

    func updateUIView(_ uiView: ICFPreviewUIView, context: Context) {
        uiView.icfConfigure(icfSession: icfSession, icfMirrored: icfMirrored)
    }
}

final class ICFPreviewUIView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    private var icfPreviewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }

    func icfConfigure(icfSession: AVCaptureSession, icfMirrored: Bool) {
        icfPreviewLayer.session = icfSession
        icfPreviewLayer.videoGravity = .resizeAspectFill
        if let icfConnection = icfPreviewLayer.connection, icfConnection.isVideoMirroringSupported {
            icfConnection.isVideoMirrored = icfMirrored
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        icfPreviewLayer.frame = bounds
    }
}

struct ICFGridOverlay: View {
    var body: some View {
        GeometryReader { icfProxy in
            Path { icfPath in
                let icfWidth = icfProxy.size.width
                let icfHeight = icfProxy.size.height
                for icfIndex in 1..<3 {
                    let icfX = icfWidth * CGFloat(icfIndex) / 3
                    icfPath.move(to: CGPoint(x: icfX, y: 0))
                    icfPath.addLine(to: CGPoint(x: icfX, y: icfHeight))
                    let icfY = icfHeight * CGFloat(icfIndex) / 3
                    icfPath.move(to: CGPoint(x: 0, y: icfY))
                    icfPath.addLine(to: CGPoint(x: icfWidth, y: icfY))
                }
            }
            .stroke(Color.white.opacity(0.6), lineWidth: 0.5)
        }
        .allowsHitTesting(false)
    }
}

struct ICFHorizonOverlay: View {
    var body: some View {
        VStack {
            Spacer()
            ZStack {
                Rectangle().fill(Color.white.opacity(0.7)).frame(width: 60, height: 1.5).offset(x: -45)
                Rectangle().fill(Color.white.opacity(0.7)).frame(width: 60, height: 1.5).offset(x: 45)
                Rectangle().fill(ICFColors.icfOrange).frame(width: 34, height: 2)
            }
            .frame(width: 160, height: 20)
            .background(Color.black.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .padding(.bottom, 260)
        }
        .allowsHitTesting(false)
    }
}

struct ICFocusReticle: View {
    var body: some View {
        Rectangle()
            .stroke(ICFColors.icfOrange, lineWidth: 1.5)
            .frame(width: 60, height: 60)
            .overlay(alignment: .topLeading) {
                Image(systemName: "sun.min")
                    .font(.system(size: 10))
                    .foregroundStyle(ICFColors.icfOrange)
                    .offset(x: 4, y: 4)
            }
            .allowsHitTesting(false)
    }
}

struct ICFCountdownSheet: View {
    @Binding var icfSeconds: Int?
    @Environment(\.dismiss) private var icfDismiss

    var body: some View {
        VStack(spacing: 12) {
            Text("倒计时")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.top, 18)
            ForEach([3, 10], id: \.self) { icfValue in
                Button {
                    icfSeconds = icfValue
                    icfDismiss()
                } label: {
                    HStack {
                        Text("\(icfValue) 秒")
                        Spacer()
                        if icfSeconds == icfValue {
                            Image(systemName: "checkmark").foregroundStyle(ICFColors.icfOrange)
                        }
                    }
                    .font(.system(size: 14))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .frame(height: 46)
                }
            }
            Button {
                icfSeconds = nil
                icfDismiss()
            } label: {
                HStack {
                    Text("关闭")
                    Spacer()
                    if icfSeconds == nil {
                        Image(systemName: "checkmark").foregroundStyle(ICFColors.icfOrange)
                    }
                }
                .font(.system(size: 14))
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .frame(height: 46)
            }
            Spacer()
        }
        .background(ICFColors.icfInk)
    }
}
