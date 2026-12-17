// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI

struct ICFClassicSettingsSheet: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss
    @Binding var icfShowStore: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    icfToggleRow("网格显示", icfValue: icfEnv.icfSettings.icfClassic.icfGrid) {
                        icfEnv.icfSettings.icfUpdateClassic { $0.icfGrid.toggle() }
                    }
                    icfToggleRow("前置拍摄镜像", icfValue: icfEnv.icfSettings.icfClassic.icfFrontMirror) {
                        icfEnv.icfSettings.icfUpdateClassic { $0.icfFrontMirror.toggle() }
                    }
                    icfToggleRow("拍照自动保存", icfValue: icfEnv.icfSettings.icfClassic.icfAutoSave) {
                        icfEnv.icfSettings.icfUpdateClassic { $0.icfAutoSave.toggle() }
                    }
                    Button {
                        icfDismiss()
                        icfShowStore = true
                    } label: {
                        Text("打开相机商店")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(ICFColors.icfOrange)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                    }
                    .padding(.top, 8)
                }
            }
            .background(ICFColors.icfInk.ignoresSafeArea())
            .navigationTitle("相机设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { icfDismiss() }
                }
            }
            .icfNavigationChrome()
        }
        .presentationDetents([.height(360)])
    }

    private func icfToggleRow(_ icfTitle: String, icfValue: Bool, icfAction: @escaping () -> Void) -> some View {
        HStack {
            Text(icfTitle)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white)
            Spacer()
            Toggle("", isOn: Binding(get: { icfValue }, set: { _ in icfAction() }))
                .labelsHidden()
                .tint(ICFColors.icfOrangeBright)
                .scaleEffect(0.8)
        }
        .padding(.horizontal, 16)
        .frame(height: 60)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.white.opacity(0.06)).frame(height: 0.5)
        }
    }
}

struct ICFCameraSettingsPage: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment

    var body: some View {
        List {
            Toggle(isOn: Binding(
                get: { icfEnv.icfSettings.icfClassic.icfGrid },
                set: { _ in icfEnv.icfSettings.icfUpdateClassic { $0.icfGrid.toggle() } }
            )) {
                Text("网格显示").foregroundStyle(.white)
            }
            .tint(ICFColors.icfOrangeBright)
            Toggle(isOn: Binding(
                get: { icfEnv.icfSettings.icfClassic.icfFrontMirror },
                set: { _ in icfEnv.icfSettings.icfUpdateClassic { $0.icfFrontMirror.toggle() } }
            )) {
                Text("前置拍摄镜像").foregroundStyle(.white)
            }
            .tint(ICFColors.icfOrangeBright)
            Toggle(isOn: Binding(
                get: { icfEnv.icfSettings.icfClassic.icfAutoSave },
                set: { _ in icfEnv.icfSettings.icfUpdateClassic { $0.icfAutoSave.toggle() } }
            )) {
                Text("拍照自动保存").foregroundStyle(.white)
            }
            .tint(ICFColors.icfOrangeBright)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(ICFColors.icfInk)
        .navigationTitle("相机设置")
        .navigationBarTitleDisplayMode(.inline)
        .icfNavigationChrome()
    }
}

struct ICFVirtualDetailSettingsView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss
    @State private var icfShowWatermarkOptions = false

    var body: some View {
        ZStack {
            ICFColors.icfInk.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Text("设置")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                    Spacer()
                    Button {
                        icfDismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                    }
                    .offset(x: 10)
                }
                .padding(.leading, 10)
                .padding(.trailing, 6)
                .padding(.top, 8)
                ScrollView {
                    VStack(spacing: 0) {
                        icfToggleRow("拍完确认", icfValue: icfEnv.icfSettings.icfVirtual.icfConfirmShot) {
                            icfEnv.icfSettings.icfUpdateVirtual { $0.icfConfirmShot.toggle() }
                        }
                        icfToggleRow("导出相册", icfValue: icfEnv.icfSettings.icfVirtual.icfExportAlbum) {
                            icfEnv.icfSettings.icfUpdateVirtual { $0.icfExportAlbum.toggle() }
                        }
                        icfToggleRow("保存地理位置", icfValue: icfEnv.icfSettings.icfVirtual.icfSaveLocation) {
                            icfToggleLocation()
                        }
                        icfToggleRow("前置镜像", icfValue: icfEnv.icfSettings.icfVirtual.icfFrontMirror) {
                            icfEnv.icfSettings.icfUpdateVirtual { $0.icfFrontMirror.toggle() }
                        }
                        icfToggleRow("网格线", icfValue: icfEnv.icfSettings.icfVirtual.icfGuides) {
                            icfEnv.icfSettings.icfUpdateVirtual { $0.icfGuides.toggle() }
                        }
                        icfToggleRow("水平仪", icfValue: icfEnv.icfSettings.icfVirtual.icfHorizon) {
                            icfEnv.icfSettings.icfUpdateVirtual { $0.icfHorizon.toggle() }
                        }
                        icfToggleRow("触感反馈", icfValue: icfEnv.icfSettings.icfVirtual.icfShutterVibration) {
                            icfEnv.icfSettings.icfUpdateVirtual { $0.icfShutterVibration.toggle() }
                        }
                        Button {
                            icfShowWatermarkOptions = true
                        } label: {
                            HStack {
                                Text("水印格式")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                                Text(ICFSettingsStore.icfWatermarkFormatTitles[min(max(icfEnv.icfSettings.icfVirtual.icfWatermarkFormat, 0), 3)])
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white.opacity(0.2))
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.35))
                            }
                            .padding(.horizontal, 16)
                            .frame(height: 60)
                            .background(Color.white.opacity(0.12))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 0)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .padding(.horizontal, 16)
                    .padding(.top, 18)
                }
            }
        }
        .confirmationDialog("水印日期格式", isPresented: $icfShowWatermarkOptions, titleVisibility: .visible) {
            ForEach(0..<4, id: \.self) { icfIndex in
                Button("\(icfEnv.icfSettings.icfVirtual.icfWatermarkFormat == icfIndex ? "✓ " : "")\(ICFSettingsStore.icfWatermarkFormatTitles[icfIndex])") {
                    icfEnv.icfSettings.icfUpdateVirtual { $0.icfWatermarkFormat = icfIndex }
                }
            }
            Button("取消", role: .cancel) {}
        }
        .preferredColorScheme(.dark)
    }

    private func icfToggleRow(_ icfTitle: String, icfValue: Bool, icfAction: @escaping () -> Void) -> some View {
        HStack {
            Text(icfTitle)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
            Spacer()
            Toggle("", isOn: Binding(get: { icfValue }, set: { _ in icfAction() }))
                .labelsHidden()
                .tint(ICFColors.icfOrangeBright)
                .scaleEffect(0.8)
        }
        .padding(.horizontal, 16)
        .frame(height: 60)
        .background(Color.white.opacity(0.12))
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.black.opacity(0.4)).frame(height: 0.5)
        }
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
