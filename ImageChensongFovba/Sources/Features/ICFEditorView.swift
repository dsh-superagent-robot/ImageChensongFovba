// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI
import UIKit

enum ICFEditorTab: Int, CaseIterable, Identifiable {
    case icfBeauty = 0
    case icfTools = 1
    case icfAdjust = 2
    case icfBackground = 3

    var id: Int { rawValue }

    var icfTitle: String {
        switch self {
        case .icfBeauty: "美颜"
        case .icfTools: "工具"
        case .icfAdjust: "调整"
        case .icfBackground: "背景"
        }
    }

    var icfSymbol: String {
        switch self {
        case .icfBeauty: "face.smiling"
        case .icfTools: "wrench.and.screwdriver"
        case .icfAdjust: "slider.horizontal.3"
        case .icfBackground: "rectangle.on.rectangle"
        }
    }
}

enum ICFEditorTool: Int, CaseIterable, Identifiable {
    case icfCrop = 1
    case icfHeal = 2
    case icfMosaic = 3
    case icfRepair = 4
    case icfBlur = 5
    case icfCutout = 6

    var id: Int { rawValue }

    var icfTitle: String {
        switch self {
        case .icfCrop: "构图"
        case .icfHeal: "消除笔"
        case .icfMosaic: "马赛克"
        case .icfRepair: "画质修复"
        case .icfBlur: "背景虚化"
        case .icfCutout: "抠图"
        }
    }

    var icfSymbol: String {
        switch self {
        case .icfCrop: "crop"
        case .icfHeal: "bandage"
        case .icfMosaic: "square.grid.3x3.fill"
        case .icfRepair: "wand.and.rays"
        case .icfBlur: "camera.filters"
        case .icfCutout: "person.crop.circle.badge.xmark"
        }
    }
}

struct ICFEditorEntryView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss

    let icfEntryFunction: Int?
    let icfInitialImage: UIImage?

    @State private var icfImage: UIImage?
    @State private var icfIsPicking = false

    var body: some View {
        ZStack {
            if let icfImage {
                ICFEditorView(icfImage: icfImage, icfEntryFunction: icfEntryFunction)
                    .environmentObject(icfEnv)
            } else {
                ZStack {
                    ICFColors.icfInk.ignoresSafeArea()
                    VStack(spacing: 16) {
                        Button {
                            icfDismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Spacer()
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 48, weight: .ultraLight))
                            .foregroundStyle(.white.opacity(0.5))
                        Text("选择一张照片开始美化")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.white)
                        Button("从相册选择") {
                            Task {
                                let icfGranted = await icfEnv.icfRequirePhotoAccess()
                                if icfGranted { icfIsPicking = true }
                            }
                        }
                        .buttonStyle(ICFPrimaryButtonStyle(icfBackground: ICFColors.icfOrange, icfForeground: .black, icfHeight: 46))
                        .frame(width: 200)
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
        .task {
            if let icfInitialImage {
                icfImage = icfInitialImage
                return
            }
            if icfImage == nil {
                try? await Task.sleep(nanoseconds: 350_000_000)
                icfIsPicking = true
            }
        }
        .icfPhotoPicker(icfIsPresented: $icfIsPicking) { icfImages in
            if let icfFirst = icfImages.first {
                icfImage = icfFirst
            }
        }
    }
}

struct ICFEditorView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss

    let icfEntryFunction: Int?

    @State private var icfBaseImage: UIImage
    @State private var icfAdjustments = ICFAdjustmentValues()
    @State private var icfBeauty = ICFBeautyPersistence.icfLoad()
    @State private var icfBackground = ICFBackgroundState()
    @State private var icfTab: ICFEditorTab = .icfTools
    @State private var icfActiveTool: ICFEditorTool?
    @State private var icfShowBeautyPanel = false
    @State private var icfPreviewImage: UIImage?
    @State private var icfIsRendering = false
    @State private var icfShowCompare = false
    @State private var icfDidAutoOpen = false
    @State private var icfShowSaveProgress = false
    @State private var icfAdjustSelection = -1
    @State private var icfAdjustHistory: [ICFAdjustAction] = []
    @State private var icfAdjustHistoryIndex = -1
    @State private var icfRenderToken = UUID()

    init(icfImage: UIImage, icfEntryFunction: Int?) {
        self.icfEntryFunction = icfEntryFunction
        _icfBaseImage = State(initialValue: icfImage)
        _icfPreviewImage = State(initialValue: icfImage)
    }

    var body: some View {
        GeometryReader { icfProxy in
            VStack(spacing: 0) {
                icfHeader
                ZStack {
                    Color(icfHex: 0x2A2A2A)
                    if let icfShown = icfShowCompare ? icfBaseImage : icfPreviewImage {
                        Image(uiImage: icfShown)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxWidth: icfProxy.size.width - 20, maxHeight: icfProxy.size.height * 0.48)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                    if icfIsRendering {
                        ProgressView().tint(.white)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onLongPressGesture(minimumDuration: 0.1, maximumDistance: 20, pressing: { icfPressing in
                    withAnimation(.easeOut(duration: 0.12)) { icfShowCompare = icfPressing }
                }, perform: {})
                .overlay(alignment: .bottom) {
                    Text("长按对比原图")
                        .font(.system(size: 9))
                        .foregroundStyle(.white.opacity(0.35))
                        .padding(.bottom, 6)
                }

                icfPanel(icfHeight: icfProxy.size.height * 0.34)
                    .frame(maxWidth: .infinity)
                    .background(ICFColors.icfInk)

                icfTabBar(icfBottomInset: icfProxy.safeAreaInsets.bottom)
            }
            .background(ICFColors.icfInk.ignoresSafeArea())
        }
        .fullScreenCover(item: $icfActiveTool) { icfTool in
            ICFToolHost(icfTool: icfTool, icfImage: icfBaseImage, icfOnApply: { icfResult in
                icfBaseImage = icfResult
                icfActiveTool = nil
                icfSchedulePreview()
            }, icfOnClose: {
                icfActiveTool = nil
            })
            .environmentObject(icfEnv)
        }
        .sheet(isPresented: $icfShowBeautyPanel) {
            ICFBeautyPanel(icfState: $icfBeauty, icfOnClose: {
                icfShowBeautyPanel = false
            }, icfOnCompare: { icfCompare in
                icfShowCompare = icfCompare
            })
            .environmentObject(icfEnv)
        }
        .onAppear {
            icfPreviewImage = icfBaseImage
            icfSchedulePreview()
            icfAutoOpenIfNeeded()
        }
        .onChange(of: icfBaseImage) { _ in icfSchedulePreview() }
        .onChange(of: icfAdjustments) { _ in icfSchedulePreview() }
        .onChange(of: icfBeauty) { icfNewValue in
            ICFBeautyPersistence.icfSave(icfNewValue)
            icfSchedulePreview()
        }
        .onChange(of: icfBackground) { _ in icfSchedulePreview() }
        .onChange(of: icfTab) { icfNewTab in
            if icfNewTab == .icfBeauty {
                icfShowBeautyPanel = true
            }
        }
    }

    private var icfHeader: some View {
        HStack {
            Button {
                icfDismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("关闭修图")
            .accessibilityIdentifier("editor.close")
            Spacer()
            Text("图片美化")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
            Spacer()
            Button {
                icfSaveToAlbum()
            } label: {
                Text("确定")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(ICFColors.icfOrange)
                    .frame(width: 52, height: 44)
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
        .background(ICFColors.icfInk)
    }

    @ViewBuilder
    private func icfPanel(icfHeight: CGFloat) -> some View {
        switch icfTab {
        case .icfBeauty:
            VStack(spacing: 10) {
                Text("选择「美颜」面板调整五官与肤质")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.55))
                Button("打开美颜面板") { icfShowBeautyPanel = true }
                    .buttonStyle(ICFPrimaryButtonStyle(icfBackground: Color.white.opacity(0.12), icfForeground: .white, icfHeight: 44))
                    .frame(width: 190)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .icfTools:
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(ICFEditorTool.allCases) { icfTool in
                    Button {
                        icfActiveTool = icfTool
                    } label: {
                        VStack(spacing: 7) {
                            Image(systemName: icfTool.icfSymbol)
                                .font(.system(size: 21, weight: .light))
                            Text(icfTool.icfTitle)
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 70)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        case .icfAdjust:
            ICFAdjustPanel(
                icfValues: $icfAdjustments,
                icfSelection: $icfAdjustSelection,
                icfHistory: $icfAdjustHistory,
                icfHistoryIndex: $icfAdjustHistoryIndex
            )
        case .icfBackground:
            ICFBackgroundPanel(icfState: $icfBackground)
        }
    }

    private func icfTabBar(icfBottomInset: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(ICFEditorTab.allCases) { icfItem in
                Button {
                    icfTab = icfItem
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: icfItem.icfSymbol)
                            .font(.system(size: 18, weight: .medium))
                        Text(icfItem.icfTitle)
                            .font(.system(size: 10))
                    }
                    .foregroundStyle(icfTab == icfItem ? ICFColors.icfOrange : Color.white.opacity(0.5))
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .background(ICFColors.icfTabBar.ignoresSafeArea(edges: .bottom))
        .padding(.bottom, 0)
    }

    private func icfSchedulePreview() {
        let icfToken = UUID()
        icfRenderToken = icfToken
        icfIsRendering = true
        Task {
            try? await Task.sleep(nanoseconds: 120_000_000)
            guard icfRenderToken == icfToken else { return }
            let icfSmall = ICFImageTool.icfResized(icfBaseImage, icfMaxDimension: 1400)
            let icfRendered = ICFImageEngine.icfRender(
                icfBase: icfSmall,
                icfAdjustments: icfAdjustments,
                icfBeauty: icfBeauty,
                icfBackground: icfBackground
            )
            guard icfRenderToken == icfToken else { return }
            icfPreviewImage = icfRendered
            icfIsRendering = false
        }
    }

    private func icfAutoOpenIfNeeded() {
        guard !icfDidAutoOpen, let icfEntryFunction else { return }
        icfDidAutoOpen = true
        Task {
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            switch icfEntryFunction {
            case 2: icfActiveTool = .icfBlur
            case 3: icfActiveTool = .icfRepair
            case 7: icfActiveTool = .icfMosaic
            case 4: icfShowBeautyPanel = true
            default: break
            }
        }
    }

    private func icfSaveToAlbum() {
        guard icfEnv.icfCheckMembershipGate() else { return }
        icfShowSaveProgress = true
        Task {
            let icfRendered = ICFImageEngine.icfRender(
                icfBase: icfBaseImage,
                icfAdjustments: icfAdjustments,
                icfBeauty: icfBeauty,
                icfBackground: icfBackground
            )
            guard let icfPNG = icfRendered.pngData() else {
                icfShowSaveProgress = false
                icfEnv.icfShowToast("保存失败，请稍后重试", icfIsError: true)
                return
            }
            do {
                let icfGranted = await icfEnv.icfPermissions.icfEnsurePhotoAdd()
                if icfGranted {
                    try await ICFAlbumStore.icfSavePNGToPhotoLibrary(icfData: icfPNG)
                    icfEnv.icfShowToast("保存成功")
                }
            } catch {
                icfEnv.icfShowToast(error.localizedDescription, icfIsError: true)
            }
            icfShowSaveProgress = false
        }
    }
}

struct ICFAdjustAction {
    let icfIndex: Int
    let icfValue: Double
}

enum ICFAdjustDefinition {
    static let icfTitles = ["亮度", "对比度", "饱和度", "曝光", "锐化", "色调", "阴影", "色彩增强"]
    static let icfRanges: [ClosedRange<Double>] = [
        -1...1, 0...2, 0...2, -10...10, -4...4, 0...180, 0...1, 0...3
    ]
    static let icfDefaults: [Double] = [0, 1, 1, 0, 0, 0, 0, 1]
}
