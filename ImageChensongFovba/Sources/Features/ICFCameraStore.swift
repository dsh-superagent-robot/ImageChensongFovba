// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI

struct ICFCameraStorePage: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss

    @State private var icfTab = 1
    @State private var icfPath = NavigationPath()

    var body: some View {
        NavigationStack(path: $icfPath) {
            VStack(spacing: 0) {
                if icfTab == 1 {
                    icfCameraList
                } else {
                    ICFSampleListView()
                }
            }
            .background(ICFColors.icfInk.ignoresSafeArea())
            .navigationTitle(icfTab == 1 ? "相机商店" : "样图")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        icfDismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .foregroundStyle(.white)
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 0) {
                    icfStoreTab("样图", icfIndex: 0)
                    icfStoreTab("配置", icfIndex: 1)
                    Button {
                        icfDismiss()
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: "arrow.uturn.backward")
                            Text("返回").font(.system(size: 10))
                        }
                        .foregroundStyle(.white.opacity(0.6))
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                    }
                }
                .background(ICFColors.icfTabBar.ignoresSafeArea(edges: .bottom))
            }
            .navigationDestination(for: ICFCameraPreset.self) { icfCamera in
                if !icfCamera.icfIsFree && !icfEnv.icfMembership.icfIsVIP {
                    ICFCameraSamplePage(icfCamera: icfCamera)
                } else {
                    ICFCameraConfigPage(icfCamera: icfCamera) {
                        icfEnv.icfSettings.icfSelectCamera(icfCamera.id)
                        icfDismiss()
                    }
                }
            }
            .toolbarBackground(ICFColors.icfInk, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }

    private var icfCameraList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                icfSection(title: "拍照", icfCameras: ICFCameraCatalog.icfPhotoCameras)
                icfSection(title: "视频", icfCameras: ICFCameraCatalog.icfVideoCameras)
            }
            .padding(.vertical, 12)
        }
    }

    private func icfSection(title: String, icfCameras: [ICFCameraPreset]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3),
                spacing: 20
            ) {
                ForEach(icfCameras) { icfCamera in
                    Button {
                        icfPath.append(icfCamera)
                    } label: {
                        ZStack(alignment: .topTrailing) {
                            VStack(spacing: 8) {
                                ZStack {
                                    LinearGradient(
                                        colors: icfCamera.icfColors.map { Color(icfHex: $0) },
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                    Image(systemName: icfCamera.icfSymbol)
                                        .font(.system(size: 27, weight: .light))
                                        .foregroundStyle(.white.opacity(0.9))
                                }
                                .frame(height: 82)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                Text(icfCamera.icfName)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(icfEnv.icfSettings.icfSelectedCameraID == icfCamera.id ? ICFColors.icfOrange : .white)
                                    .lineLimit(1)
                            }
                            .padding(5)
                            .background(ICFColors.icfCard)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(
                                        icfEnv.icfSettings.icfSelectedCameraID == icfCamera.id ? Color.white : Color.white.opacity(0.5),
                                        lineWidth: 1
                                    )
                            }
                            if !icfCamera.icfIsFree {
                                Text("VIP")
                                    .font(.system(size: 7, weight: .bold))
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 2)
                                    .background(ICFColors.icfOrange)
                                    .clipShape(Capsule())
                                    .padding(6)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func icfStoreTab(_ icfTitle: String, icfIndex: Int) -> some View {
        Button {
            icfTab = icfIndex
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icfIndex == 0 ? "photo.on.rectangle" : "slider.horizontal.3")
                Text(icfTitle).font(.system(size: 10))
            }
            .foregroundStyle(icfTab == icfIndex ? ICFColors.icfOrange : .white.opacity(0.6))
            .frame(maxWidth: .infinity)
            .frame(height: 54)
        }
        .buttonStyle(.plain)
    }
}

struct ICFCameraConfigPage: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    let icfCamera: ICFCameraPreset
    var icfOnUse: () -> Void

    private var icfSegments: [ICFCameraSegment] {
        icfCamera.icfSegments.filter { $0.icfKind != 7 }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 10) {
                    ZStack {
                        LinearGradient(
                            colors: icfCamera.icfColors.map { Color(icfHex: $0) },
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        Image(systemName: icfCamera.icfSymbol)
                            .font(.system(size: 34, weight: .light))
                            .foregroundStyle(.white)
                    }
                    .frame(width: 80, height: 80)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    Text(icfCamera.icfName)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .padding(.top, 10)

                if icfSegments.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "camera.metering.unknown")
                            .font(.system(size: 38, weight: .ultraLight))
                            .foregroundStyle(.white.opacity(0.35))
                        Text("这台相机没有可配置项")
                            .font(.system(size: 12))
                            .foregroundStyle(ICFColors.icfMuted)
                    }
                    .frame(height: 180)
                } else {
                    VStack(spacing: 0) {
                        ForEach(icfSegments) { icfSegment in
                            VStack(alignment: .leading, spacing: 10) {
                                Text(icfSegment.icfTitle)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.7))
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 10) {
                                        ForEach(icfSegment.icfOptions) { icfOption in
                                            let icfSelected = icfEnv.icfCameraConfig.icfSelection(icfCameraID: icfCamera.id, icfSegment: icfSegment) == icfOption.icfValue
                                            Button {
                                                icfEnv.icfCameraConfig.icfSelect(icfCameraID: icfCamera.id, icfSegment: icfSegment, icfValue: icfOption.icfValue)
                                            } label: {
                                                VStack(spacing: 4) {
                                                    ZStack {
                                                        RoundedRectangle(cornerRadius: 8)
                                                            .fill(Color.white.opacity(0.08))
                                                        Image(systemName: icfOption.icfSymbol)
                                                            .font(.system(size: 18, weight: .light))
                                                            .foregroundStyle(.white)
                                                    }
                                                    .frame(width: 56, height: 56)
                                                    .overlay {
                                                        RoundedRectangle(cornerRadius: 8)
                                                            .stroke(icfSelected ? ICFColors.icfOrangeBright : Color.clear, lineWidth: 2)
                                                    }
                                                    Text(icfOption.icfLabel)
                                                        .font(.system(size: 9))
                                                        .foregroundStyle(icfSelected ? ICFColors.icfOrange : .white.opacity(0.6))
                                                        .lineLimit(1)
                                                }
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                    .padding(.vertical, 8)
                                }
                            }
                            .padding(12)
                            .background(ICFColors.icfCard)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                }
                Button("使用这台相机") {
                    icfOnUse()
                }
                .buttonStyle(ICFPrimaryButtonStyle(icfBackground: ICFColors.icfOrange, icfForeground: .black))
                .padding(.horizontal, 16)
                .padding(.bottom, 20)
            }
            .padding(.horizontal, 16)
        }
        .background(ICFColors.icfInk.ignoresSafeArea())
        .navigationTitle("相机配置")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(ICFColors.icfInk, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

struct ICFCameraSamplePage: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    let icfCamera: ICFCameraPreset

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                ZStack(alignment: .top) {
                    LinearGradient(
                        colors: icfCamera.icfColors.map { Color(icfHex: $0) },
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(height: 390)
                    Image(systemName: icfCamera.icfSymbol)
                        .font(.system(size: 120, weight: .ultraLight))
                        .foregroundStyle(.white.opacity(0.5))
                        .padding(.top, 80)
                    if !icfEnv.icfMembership.icfIsVIP {
                        VStack {
                            Capsule()
                                .fill(Color.black.opacity(0.55))
                                .frame(width: 140, height: 4)
                                .padding(.top, 14)
                            Spacer()
                        }
                    }
                }
                .frame(height: 390)
                .clipped()
                VStack(spacing: 6) {
                    Text(icfCamera.icfName)
                        .font(.system(size: 24, weight: .semibold, design: .serif))
                        .foregroundStyle(.white)
                    Text("会员专享胶片相机")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.55))
                }
                .padding(.top, 20)
                Spacer()
                if !icfEnv.icfMembership.icfIsVIP {
                    Button("开通会员解锁") {
                        icfEnv.icfPresentPaywall()
                    }
                    .buttonStyle(ICFPrimaryButtonStyle(icfBackground: ICFColors.icfOrange, icfForeground: .black, icfHeight: 50))
                    .frame(width: 240)
                    .padding(.bottom, 24)
                } else {
                    Text("会员已解锁")
                        .font(.system(size: 13))
                        .foregroundStyle(ICFColors.icfOrange)
                        .padding(.bottom, 24)
                }
            }
        }
        .navigationTitle("样图")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.black, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

struct ICFSampleListView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                ForEach(ICFCameraCatalog.icfAll) { icfCamera in
                    ZStack(alignment: .bottomLeading) {
                        LinearGradient(
                            colors: icfCamera.icfColors.map { Color(icfHex: $0) },
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        Image(systemName: icfCamera.icfSymbol)
                            .font(.system(size: 70, weight: .ultraLight))
                            .foregroundStyle(.white.opacity(0.4))
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                            .padding(.trailing, 20)
                        Text(icfCamera.icfName)
                            .font(.system(size: 18, weight: .semibold, design: .serif))
                            .foregroundStyle(.white)
                            .padding(14)
                    }
                    .frame(height: 150)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 16)
                }
            }
            .padding(.vertical, 12)
        }
    }
}
