// Architecture: MVIStateMachine
// Layer: Presentation
import CoreMedia
import SwiftUI

struct ICFZoomPanel: View {
    let icfZoomFactor: CGFloat
    var icfOnSelect: (CGFloat) -> Void

    private let icfTiers: [(String, CGFloat)] = [("24", 1.0), ("35", 1.5), ("50", 2.2), ("80", 3.4)]

    var body: some View {
        HStack(spacing: 15) {
            ForEach(icfTiers, id: \.0) { icfTier in
                let icfActive = abs(icfZoomFactor - icfTier.1) < 0.08
                Button {
                    icfOnSelect(icfTier.1)
                } label: {
                    Text(icfTier.0)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(icfActive ? .black : .white)
                        .frame(width: 40, height: 40)
                        .background(icfActive ? Color.white : Color.clear)
                        .overlay {
                            Circle().stroke(Color.white.opacity(icfActive ? 0 : 0.2), lineWidth: 2)
                        }
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 58)
        .background(ICFColors.icfInk)
    }
}

struct ICFWhiteBalancePanel: View {
    let icfIsToneAdjustable: Bool
    @State private var icfTemperature: CGFloat = 5500
    @State private var icfTint: CGFloat = 0
    @State private var icfPreset = 0

    private var icfPresets: [(String, Int)] { [("自动", 0), ("❄️", 2), ("☀️", 1)] }

    var body: some View {
        VStack(spacing: 10) {
            Text("\(Int(icfTemperature))K  \(icfTint > 0 ? "+" : "")\(Int(icfTint))")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white)
            GeometryReader { icfProxy in
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.6, green: 0.8, blue: 1.0),
                                    .white,
                                    Color(red: 1.0, green: 0.8, blue: 0.6)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                    Path { icfPath in
                        let icfY = icfProxy.size.height * (0.5 + (icfTint / 150) * 0.4)
                        icfPath.move(to: CGPoint(x: 0, y: icfY))
                        icfPath.addLine(to: CGPoint(x: icfProxy.size.width, y: icfY))
                        let icfX = icfProxy.size.width * ((icfTemperature - 3000) / 5000)
                        icfPath.move(to: CGPoint(x: icfX, y: 0))
                        icfPath.addLine(to: CGPoint(x: icfX, y: icfProxy.size.height))
                    }
                    .stroke(Color.black.opacity(0.55), style: StrokeStyle(lineWidth: 1, dash: [4, 2]))
                    Circle()
                        .fill(Color.black)
                        .frame(width: 16, height: 16)
                        .position(
                            x: min(max(8, icfProxy.size.width * ((icfTemperature - 3000) / 5000)), icfProxy.size.width - 8),
                            y: min(max(8, icfProxy.size.height * (0.5 + (icfTint / 150) * 0.4)), icfProxy.size.height - 8)
                        )
                }
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { icfValue in
                            icfTemperature = min(8000, max(3000, 3000 + (icfValue.location.x / max(icfProxy.size.width, 1)) * 5000))
                            if icfIsToneAdjustable {
                                icfTint = min(150, max(-150, ((icfValue.location.y / max(icfProxy.size.height, 1)) - 0.5) / 0.4 * 150))
                            } else {
                                icfTint = 0
                            }
                        }
                )
            }
            .frame(height: 54)
            .padding(.horizontal, 12)
            HStack(spacing: 18) {
                ForEach(icfPresets, id: \.1) { icfItem in
                    Button {
                        icfPreset = icfItem.1
                    } label: {
                        Text(icfItem.0)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(icfPreset == icfItem.1 ? .black : .white)
                            .frame(width: 40, height: 40)
                            .background(icfPreset == icfItem.1 ? Color.white : Color.clear)
                            .overlay {
                                Circle().stroke(Color.white.opacity(icfPreset == icfItem.1 ? 0 : 0.5), lineWidth: 1)
                            }
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.bottom, 8)
        }
        .frame(height: 136)
        .background(ICFColors.icfInk)
        .transition(.opacity)
    }
}

struct ICFExposurePanel: View {
    @ObservedObject var icfCamera: ICFCameraService
    let icfAllowsManual: Bool
    @State private var icfEV: Double = 0
    @State private var icfIsManual = false
    @State private var icfISOIndex: Double = 0
    @State private var icfShutterIndex: Double = 0

    private let icfISOTable: [Float] = [25, 32, 40, 50, 64, 80, 100, 125, 160, 200, 250, 320, 400, 500, 640, 800, 1000, 1250, 1600, 2000, 2500, 3200, 4000, 5000, 6400]
    private let icfShutterTable: [Double] = [2, 4, 8, 15, 30, 60, 125, 250, 500, 1000, 2000, 4000, 8000, 16000, 32000]

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 15) {
                Button {
                    icfEV = 0
                    icfIsManual = false
                    icfCamera.icfResetExposure()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 40)
                }
                Button {
                    icfIsManual = false
                    icfEV = 0
                    icfCamera.icfResetExposure()
                } label: {
                    Image(systemName: "a.circle")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(icfIsManual ? .white.opacity(0.5) : ICFColors.icfOrange)
                        .frame(width: 40, height: 40)
                }
                VStack(spacing: 2) {
                    Text(String(format: "%.1f", icfEV))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                    Slider(
                        value: Binding(
                            get: { icfEV },
                            set: { icfValue in
                                icfEV = min(5, max(-5, icfValue))
                                icfCamera.icfSetExposureBias(Float(icfEV))
                            }
                        ),
                        in: -5...5
                    )
                    .tint(ICFColors.icfOrange)
                    .frame(height: 18)
                }
                if icfAllowsManual {
                    Button {
                        icfIsManual.toggle()
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(icfIsManual ? ICFColors.icfOrange : .white)
                            .frame(width: 32, height: 40)
                    }
                }
            }
            .padding(.horizontal, 12)
            if icfIsManual {
                HStack(spacing: 12) {
                    VStack(spacing: 2) {
                        Text("ISO \(Int(icfISOTable[Int(icfISOIndex)]))")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.white)
                        Slider(value: $icfISOIndex, in: 0...Double(icfISOTable.count - 1), step: 1)
                            .tint(ICFColors.icfOrange)
                    }
                    VStack(spacing: 2) {
                        Text("快门 1/\(Int(icfShutterTable[Int(icfShutterIndex)]))")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.white)
                        Slider(value: $icfShutterIndex, in: 0...Double(icfShutterTable.count - 1), step: 1)
                            .tint(ICFColors.icfOrange)
                    }
                }
                .padding(.horizontal, 12)
                .onChange(of: icfISOIndex) { _ in
                    icfApplyManual()
                }
                .onChange(of: icfShutterIndex) { _ in
                    icfApplyManual()
                }
            }
        }
        .frame(height: icfIsManual ? 120 : 68)
        .background(ICFColors.icfInk)
    }

    private func icfApplyManual() {
        let icfISO = icfISOTable[Int(icfISOIndex)]
        let icfDenominator = icfShutterTable[Int(icfShutterIndex)]
        icfCamera.icfSetManualExposure(icfISO: icfISO, icfDuration: CMTime(value: 1, timescale: CMTimeScale(icfDenominator)))
    }
}

struct ICFVirtualMorePanel: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Binding var icfShowSettings: Bool
    var icfOnDismiss: () -> Void
    @State private var icfSaveLocationUnavailable = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture { icfOnDismiss() }
            VStack {
                Spacer()
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        icfToggle(icfSymbol: "location.fill", icfActive: icfEnv.icfSettings.icfVirtual.icfSaveLocation, icfAction: icfToggleLocation)
                        icfToggle(icfSymbol: "level", icfActive: icfEnv.icfSettings.icfVirtual.icfHorizon) {
                            icfEnv.icfSettings.icfUpdateVirtual { $0.icfHorizon.toggle() }
                        }
                        icfToggle(icfSymbol: "grid", icfActive: icfEnv.icfSettings.icfVirtual.icfGuides) {
                            icfEnv.icfSettings.icfUpdateVirtual { $0.icfGuides.toggle() }
                        }
                    }
                    HStack(spacing: 8) {
                        Button {
                            icfEnv.icfSettings.icfUpdateVirtual { $0.icfZoomMode = $0.icfZoomMode == 0 ? 1 : 0 }
                        } label: {
                            Image(systemName: "crop")
                                .font(.system(size: 18, weight: .medium))
                                .foregroundStyle(.white)
                                .frame(width: 118, height: 50)
                                .background(Color.white.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                .opacity(icfEnv.icfSettings.icfVirtual.icfZoomMode == 0 ? 1 : 0.5)
                        }
                        .disabled(icfEnv.icfCameraKindIsVirtualSelected)
                        Button {
                            icfOnDismiss()
                            icfShowSettings = true
                        } label: {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 18, weight: .medium))
                                .foregroundStyle(.white)
                                .frame(width: 50, height: 50)
                                .background(Color.white.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        }
                    }
                }
                .frame(width: 216, height: 148)
                .background(Color.black.opacity(0.8))
                .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                .padding(.bottom, 190)
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.8)))
        .task {
            _ = icfSaveLocationUnavailable
        }
    }

    private func icfToggle(icfSymbol: String, icfActive: Bool, icfAction: @escaping () -> Void) -> some View {
        Button(action: icfAction) {
            Image(systemName: icfSymbol)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(icfActive ? .black : .white)
                .frame(width: 50, height: 50)
                .background(icfActive ? Color.white : Color.white.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func icfToggleLocation() {
        if icfEnv.icfSettings.icfVirtual.icfSaveLocation {
            icfEnv.icfSettings.icfUpdateVirtual { $0.icfSaveLocation = false }
            return
        }
        switch icfEnv.icfLocation.icfAuthorization {
        case .authorizedWhenInUse, .authorizedAlways:
            icfEnv.icfSettings.icfUpdateVirtual { $0.icfSaveLocation = true }
        case .denied, .restricted:
            icfSaveLocationUnavailable = true
            icfEnv.icfShowToast("无法获取位置", icfIsError: true)
        default:
            Task {
                _ = await icfEnv.icfLocation.icfRequestLocation()
                if icfEnv.icfLocation.icfAuthorization == .authorizedWhenInUse || icfEnv.icfLocation.icfAuthorization == .authorizedAlways {
                    icfEnv.icfSettings.icfUpdateVirtual { $0.icfSaveLocation = true }
                }
            }
        }
    }
}

struct ICFClassicMorePanel: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    var icfOnDismiss: () -> Void
    var icfShowSettings: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture { icfOnDismiss() }
            VStack(spacing: 0) {
                Spacer()
                VStack(spacing: 0) {
                    icfRow("网格显示", icfValue: icfEnv.icfSettings.icfClassic.icfGrid) {
                        icfEnv.icfSettings.icfUpdateClassic { $0.icfGrid.toggle() }
                    }
                    icfRow("前置拍摄镜像", icfValue: icfEnv.icfSettings.icfClassic.icfFrontMirror) {
                        icfEnv.icfSettings.icfUpdateClassic { $0.icfFrontMirror.toggle() }
                    }
                    icfRow("拍照自动保存", icfValue: icfEnv.icfSettings.icfClassic.icfAutoSave) {
                        icfEnv.icfSettings.icfUpdateClassic { $0.icfAutoSave.toggle() }
                    }
                    Button {
                        icfShowSettings()
                        icfOnDismiss()
                    } label: {
                        Text("更多相机设置")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(ICFColors.icfOrange)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                    }
                    Button("完成") { icfOnDismiss() }
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(ICFColors.icfOrange.opacity(0.9))
                }
                .frame(width: 300)
                .background(ICFColors.icfInk)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .padding(.bottom, 200)
            }
        }
        .transition(.opacity)
    }

    private func icfRow(_ icfTitle: String, icfValue: Bool, icfAction: @escaping () -> Void) -> some View {
        HStack {
            Text(icfTitle)
                .font(.system(size: 14))
                .foregroundStyle(.white)
            Spacer()
            Toggle("", isOn: Binding(get: { icfValue }, set: { _ in icfAction() }))
                .labelsHidden()
                .tint(ICFColors.icfOrangeBright)
                .scaleEffect(0.8)
        }
        .padding(.horizontal, 18)
        .frame(height: 52)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5)
        }
    }
}

extension ICFAppEnvironment {
    var icfCameraKindIsVirtualSelected: Bool {
        ICFCameraCatalog.icfCamera(icfSettings.icfSelectedCameraID).icfKind == .icfVirtual
    }
}
