// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI
import UIKit

enum ICFCollageMode: Int {
    case icfNine = 0
    case icfIrregular = 1
    case icfLong = 2

    var icfTitle: String {
        switch self {
        case .icfNine: "九宫格"
        case .icfIrregular: "照片拼图"
        case .icfLong: "长图拼接"
        }
    }
}

struct ICFCollageCell: Hashable {
    let icfRect: CGRect
    let icfPolygon: [CGPoint]
}

struct ICFCollageTemplate: Identifiable, Hashable {
    let id: String
    let icfCellCount: Int
    let icfCells: [ICFCollageCell]
}

enum ICFCollageTemplates {
    static let icfAll: [ICFCollageTemplate] = {
        var icfTemplates: [ICFCollageTemplate] = []
        for icfCount in 2...5 {
            for icfVariant in 0..<6 {
                icfTemplates.append(icfMake(count: icfCount, variant: icfVariant))
            }
        }
        return icfTemplates
    }()

    static func icfMake(count: Int, variant: Int) -> ICFCollageTemplate {
        var icfCells: [ICFCollageCell] = []
        switch count {
        case 2:
            switch variant {
            case 0:
                icfCells = [icfCell(0, 0, 1, 0.5), icfCell(0, 0.5, 1, 0.5)]
            case 1:
                icfCells = [icfCell(0, 0, 0.5, 1), icfCell(0.5, 0, 0.5, 1)]
            case 2:
                icfCells = [
                    ICFCollageCell(icfRect: CGRect(x: 0, y: 0, width: 1, height: 1), icfPolygon: [CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 0, y: 1)]),
                    ICFCollageCell(icfRect: CGRect(x: 0, y: 0, width: 1, height: 1), icfPolygon: [CGPoint(x: 1, y: 0), CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 1)])
                ]
            case 3:
                icfCells = [icfCell(0, 0, 1, 0.62), icfCell(0.06, 0.66, 0.88, 0.28)]
            case 4:
                icfCells = [icfCell(0.06, 0.06, 0.4, 0.88), icfCell(0.52, 0.06, 0.42, 0.88)]
            default:
                icfCells = [icfCell(0, 0, 1, 0.48), icfCell(0, 0.5, 1, 0.5)]
            }
        case 3:
            switch variant {
            case 0:
                icfCells = [icfCell(0, 0, 1.0 / 3, 1), icfCell(1.0 / 3, 0, 1.0 / 3, 1), icfCell(2.0 / 3, 0, 1.0 / 3, 1)]
            case 1:
                icfCells = [icfCell(0, 0, 1, 1.0 / 3), icfCell(0, 1.0 / 3, 1, 1.0 / 3), icfCell(0, 2.0 / 3, 1, 1.0 / 3)]
            case 2:
                icfCells = [icfCell(0, 0, 0.58, 1), icfCell(0.6, 0, 0.4, 0.49), icfCell(0.6, 0.51, 0.4, 0.49)]
            case 3:
                icfCells = [icfCell(0, 0, 1, 0.5), icfCell(0, 0.52, 0.49, 0.48), icfCell(0.51, 0.52, 0.49, 0.48)]
            case 4:
                icfCells = [icfCell(0.05, 0.05, 0.42, 0.42), icfCell(0.53, 0.05, 0.42, 0.42), icfCell(0.05, 0.53, 0.9, 0.42)]
            default:
                icfCells = [icfCell(0, 0, 0.5, 0.5), icfCell(0.5, 0.5, 0.5, 0.5), icfCell(0, 0.5, 0.5, 0.5)]
            }
        case 4:
            switch variant {
            case 0:
                icfCells = [icfCell(0, 0, 0.5, 0.5), icfCell(0.5, 0, 0.5, 0.5), icfCell(0, 0.5, 0.5, 0.5), icfCell(0.5, 0.5, 0.5, 0.5)]
            case 1:
                icfCells = (0..<4).map { icfCell(CGFloat($0) * 0.25, 0, 0.25, 1) }
            case 2:
                icfCells = [icfCell(0, 0, 0.62, 1), icfCell(0.64, 0, 0.36, 0.32), icfCell(0.64, 0.34, 0.36, 0.32), icfCell(0.64, 0.68, 0.36, 0.32)]
            case 3:
                icfCells = [icfCell(0, 0, 0.34, 0.5), icfCell(0.34, 0, 0.33, 0.5), icfCell(0.67, 0, 0.33, 0.5), icfCell(0, 0.5, 1, 0.5)]
            case 4:
                icfCells = [icfCell(0.03, 0.03, 0.46, 0.46), icfCell(0.51, 0.03, 0.46, 0.46), icfCell(0.03, 0.51, 0.46, 0.46), icfCell(0.51, 0.51, 0.46, 0.46)]
            default:
                icfCells = [icfCell(0, 0, 1, 0.3), icfCell(0, 0.32, 1, 0.3), icfCell(0, 0.64, 1, 0.18), icfCell(0, 0.84, 1, 0.16)]
            }
        default:
            switch variant {
            case 0:
                icfCells = [icfCell(0, 0, 0.5, 0.4), icfCell(0.5, 0, 0.5, 0.4), icfCell(0, 0.4, 0.33, 0.3), icfCell(0.33, 0.4, 0.34, 0.3), icfCell(0.67, 0.4, 0.33, 0.3), icfCell(0, 0.7, 1, 0.3)]
            case 1:
                icfCells = (0..<5).map { icfCell(CGFloat($0) * 0.2, 0, 0.2, 1) }
            case 2:
                icfCells = [icfCell(0, 0, 1, 0.4), icfCell(0, 0.42, 0.33, 0.58), icfCell(0.33, 0.42, 0.34, 0.58), icfCell(0.67, 0.42, 0.33, 0.58), icfCell(0.5, 0, 0.5, 0.4)]
            case 3:
                icfCells = [icfCell(0, 0, 0.4, 0.5), icfCell(0.4, 0, 0.3, 0.5), icfCell(0.7, 0, 0.3, 0.5), icfCell(0, 0.5, 0.5, 0.5), icfCell(0.5, 0.5, 0.5, 0.5)]
            case 4:
                icfCells = [icfCell(0.03, 0.03, 0.31, 0.31), icfCell(0.35, 0.03, 0.31, 0.31), icfCell(0.67, 0.03, 0.3, 0.31), icfCell(0.03, 0.35, 0.45, 0.62), icfCell(0.5, 0.35, 0.47, 0.62)]
            default:
                icfCells = [icfCell(0, 0, 1, 0.24), icfCell(0, 0.26, 1, 0.24), icfCell(0, 0.52, 1, 0.24), icfCell(0.25, 0.78, 0.5, 0.22), icfCell(0, 0.78, 0.24, 0.22)]
            }
        }
        return ICFCollageTemplate(id: "\(count)-\(variant)", icfCellCount: count, icfCells: icfCells)
    }

    static func icfCell(_ icfX: CGFloat, _ icfY: CGFloat, _ icfW: CGFloat, _ icfH: CGFloat) -> ICFCollageCell {
        ICFCollageCell(
            icfRect: CGRect(x: icfX, y: icfY, width: icfW, height: icfH),
            icfPolygon: [CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 1)]
        )
    }

    static func icfTemplates(for icfCount: Int) -> [ICFCollageTemplate] {
        icfAll.filter { $0.icfCellCount == icfCount }
    }
}

enum ICFCollageRenderer {
    static func icfIrregular(_ icfImages: [UIImage], icfTemplate: ICFCollageTemplate, icfSize: CGFloat = 1080) -> UIImage {
        let icfCanvas = CGSize(width: icfSize, height: icfSize)
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = true
        return UIGraphicsImageRenderer(size: icfCanvas, format: icfFormat).image { icfContext in
            UIColor(white: 0.94, alpha: 1).setFill()
            icfContext.fill(CGRect(origin: .zero, size: icfCanvas))
            for (icfIndex, icfCell) in icfTemplate.icfCells.enumerated() {
                let icfRect = CGRect(
                    x: icfCell.icfRect.minX * icfCanvas.width,
                    y: icfCell.icfRect.minY * icfCanvas.height,
                    width: icfCell.icfRect.width * icfCanvas.width,
                    height: icfCell.icfRect.height * icfCanvas.height
                )
                let icfPath = UIBezierPath()
                for (icfPointIndex, icfPoint) in icfCell.icfPolygon.enumerated() {
                    let icfMapped = CGPoint(x: icfRect.minX + icfPoint.x * icfRect.width, y: icfRect.minY + icfPoint.y * icfRect.height)
                    if icfPointIndex == 0 { icfPath.move(to: icfMapped) } else { icfPath.addLine(to: icfMapped) }
                }
                icfPath.close()
                icfContext.cgContext.saveGState()
                icfPath.addClip()
                if icfIndex < icfImages.count {
                    let icfImage = icfImages[icfIndex]
                    let icfScale = max(icfRect.width / icfImage.size.width, icfRect.height / icfImage.size.height)
                    let icfDrawSize = CGSize(width: icfImage.size.width * icfScale, height: icfImage.size.height * icfScale)
                    icfImage.draw(in: CGRect(x: icfRect.midX - icfDrawSize.width / 2, y: icfRect.midY - icfDrawSize.height / 2, width: icfDrawSize.width, height: icfDrawSize.height))
                } else {
                    UIColor(white: 0.82, alpha: 1).setFill()
                    icfContext.fill(icfRect)
                }
                icfContext.cgContext.restoreGState()
                UIColor.white.setStroke()
                icfPath.lineWidth = 2
                icfPath.stroke()
            }
        }
    }

    static func icfNineGrid(_ icfImage: UIImage, icfSize: CGFloat = 900) -> [UIImage] {
        let icfSquared = ICFImageTool.icfSquare(icfImage)
        guard let icfCG = icfSquared.cgImage else { return [] }
        let icfSide = CGFloat(icfCG.width) / 3.0
        var icfResults: [UIImage] = []
        for icfRow in 0..<3 {
            for icfColumn in 0..<3 {
                let icfRect = CGRect(x: CGFloat(icfColumn) * icfSide, y: CGFloat(icfRow) * icfSide, width: icfSide, height: icfSide)
                if let icfSliced = icfCG.cropping(to: icfRect) {
                    icfResults.append(UIImage(cgImage: icfSliced, scale: 1, orientation: .up))
                }
            }
        }
        return icfResults
    }

    static func icfLong(_ icfImages: [UIImage], icfWidth: CGFloat = 1080, icfGap: CGFloat = 0) -> UIImage {
        guard !icfImages.isEmpty else { return UIImage() }
        let icfSizes = icfImages.map { icfImage -> CGSize in
            let icfHeight = icfWidth * icfImage.size.height / max(icfImage.size.width, 1)
            return CGSize(width: icfWidth, height: icfHeight)
        }
        let icfTotalHeight = icfSizes.reduce(0) { $0 + $1.height } + icfGap * CGFloat(max(0, icfImages.count - 1))
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: icfWidth, height: icfTotalHeight), format: icfFormat).image { _ in
            var icfY: CGFloat = 0
            for (icfIndex, icfImage) in icfImages.enumerated() {
                let icfSize = icfSizes[icfIndex]
                icfImage.draw(in: CGRect(x: 0, y: icfY, width: icfSize.width, height: icfSize.height))
                icfY += icfSize.height + icfGap
            }
        }
    }

    static func icfThumbnail(_ icfTemplate: ICFCollageTemplate, icfSize: CGFloat = 60) -> UIImage {
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: icfSize, height: icfSize), format: icfFormat).image { icfContext in
            UIColor(white: 0.9, alpha: 1).setFill()
            icfContext.fill(CGRect(x: 0, y: 0, width: icfSize, height: icfSize))
            for icfCell in icfTemplate.icfCells {
                let icfRect = CGRect(
                    x: icfCell.icfRect.minX * icfSize + 2,
                    y: icfCell.icfRect.minY * icfSize + 2,
                    width: max(0, icfCell.icfRect.width * icfSize - 4),
                    height: max(0, icfCell.icfRect.height * icfSize - 4)
                )
                UIColor(white: 0.35, alpha: 1).setFill()
                icfContext.fill(icfRect)
            }
        }
    }
}

struct ICFCollageCategoryPage: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @State private var icfPage = 0
    @State private var icfIsPicking = false
    @State private var icfMode: ICFCollageMode = .icfNine
    @State private var icfImages: [UIImage] = []
    @State private var icfShowResult = false

    private let icfTitles = ["朋友圈创意神器", "艺术图片随意搭配", "图片一键秒出长图效果"]
    private let icfDescriptions = ["一张照片，切成九宫格\n发朋友圈刚刚好", "选几张照片，挑一个模板\n拼成专属于你的画面", "把旅途和日常连成一张长图\n一次看完所有故事"]
    private let icfColors: [[UInt32]] = [[0xE6B48A, 0x4C3B30], [0x9C86C7, 0x33283F], [0x7FB4C6, 0x273B46]]

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.white.ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer(minLength: 20)
                TabView(selection: $icfPage) {
                    ForEach(0..<3, id: \.self) { icfIndex in
                        VStack(spacing: 14) {
                            ZStack {
                                LinearGradient(colors: icfColors[icfIndex].map { Color(icfHex: $0) }, startPoint: .topLeading, endPoint: .bottomTrailing)
                                Image(systemName: ["square.grid.3x3", "square.grid.2x2", "rectangle.split.1x2"][icfIndex])
                                    .font(.system(size: 72, weight: .ultraLight))
                                    .foregroundStyle(.white.opacity(0.6))
                            }
                            .frame(width: 280, height: 280)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            Text(icfTitles[icfIndex])
                                .font(.system(size: 19, weight: .semibold, design: .serif))
                                .foregroundStyle(Color(icfHex: 0x24201C))
                            Text(icfDescriptions[icfIndex])
                                .font(.system(size: 12))
                                .lineSpacing(5)
                                .multilineTextAlignment(.center)
                                .foregroundStyle(Color(icfHex: 0xC2C7CE))
                        }
                        .tag(icfIndex)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: 420)
                Spacer(minLength: 120)
            }
            VStack(spacing: 10) {
                HStack(spacing: 22) {
                    Button {
                        icfPage = max(0, icfPage - 1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(icfPage == 0 ? Color.black.opacity(0.12) : Color.black.opacity(0.6))
                            .frame(width: 40, height: 40)
                    }
                    .disabled(icfPage == 0)
                    HStack(spacing: 6) {
                        ForEach(0..<3, id: \.self) { icfIndex in
                            Circle()
                                .fill(icfIndex == icfPage ? ICFColors.icfOrange : Color(icfHex: 0xD8D8D8))
                                .frame(width: 6, height: 6)
                        }
                    }
                    Button {
                        icfPage = min(2, icfPage + 1)
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(icfPage == 2 ? Color.black.opacity(0.12) : Color.black.opacity(0.6))
                            .frame(width: 40, height: 40)
                    }
                    .disabled(icfPage == 2)
                }
                Button("制作") {
                    icfStartCreate()
                }
                .buttonStyle(ICFPrimaryButtonStyle(icfBackground: ICFColors.icfOrange, icfForeground: .black, icfHeight: 50))
                .padding(.horizontal, 24)
            }
            .padding(.bottom, 12)
        }
        .navigationTitle("拼图")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbarBackground(.white, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .icfPhotoPicker(
            icfIsPresented: $icfIsPicking,
            icfSelectionLimit: icfPage == 1 ? 5 : (icfPage == 2 ? 15 : 1),
            icfCropsSquare: icfPage == 0
        ) { icfSelected in
            icfImages = icfSelected
            icfMode = icfPage == 0 ? .icfNine : (icfPage == 1 ? .icfIrregular : .icfLong)
            if icfMode == .icfLong && icfImages.count < 2 {
                icfEnv.icfShowToast("请至少选择2张图片", icfIsError: true)
                return
            }
            icfShowResult = true
        }
        .navigationDestination(isPresented: $icfShowResult) {
            ICFCollageResultPage(icfImages: icfImages, icfMode: icfMode)
                .environmentObject(icfEnv)
        }
        .onAppear {
            icfEnv.icfHidesTabBar = true
        }
    }

    private func icfStartCreate() {
        guard icfEnv.icfCheckMembershipGate() else { return }
        Task {
            let icfGranted = await icfEnv.icfRequirePhotoAccess()
            if icfGranted {
                icfIsPicking = true
            }
        }
    }
}

struct ICFCollageResultPage: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss
    @State private var icfImages: [UIImage]
    let icfMode: ICFCollageMode

    @State private var icfTemplates = ICFCollageTemplates.icfAll
    @State private var icfSelectedTemplate: ICFCollageTemplate?
    @State private var icfTemplateStyle = 0
    @State private var icfIsEditing = false
    @State private var icfRenderedImage: UIImage?
    @State private var icfNineImages: [UIImage] = []
    @State private var icfShowShare = false
    @State private var icfShowDeleteAlert = false

    init(icfImages: [UIImage], icfMode: ICFCollageMode) {
        _icfImages = State(initialValue: icfImages)
        self.icfMode = icfMode
        _icfSelectedTemplate = State(initialValue: nil)
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Color(icfHex: 0x2A2A2A)
                if icfMode == .icfNine {
                    icfNineGrid
                } else if icfMode == .icfIrregular {
                    if let icfRenderedImage {
                        Image(uiImage: icfRenderedImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .padding(16)
                    }
                } else {
                    icfLongPreview
                    if icfIsEditing {
                        Color.black.opacity(0.3).allowsHitTesting(false)
                    }
                }
            }
            .frame(maxHeight: .infinity)
            if icfMode == .icfIrregular {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(icfTemplates) { icfTemplate in
                            Button {
                                icfSelectedTemplate = icfTemplate
                                icfRenderIrregular()
                            } label: {
                                Image(uiImage: ICFCollageRenderer.icfThumbnail(icfTemplate))
                                    .resizable()
                                    .frame(width: 60, height: 60)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(icfSelectedTemplate?.id == icfTemplate.id ? ICFColors.icfOrange : Color.clear, lineWidth: 2)
                                    }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                }
            }
            if icfMode == .icfLong {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(0..<2, id: \.self) { icfIndex in
                            Button {
                                icfTemplateStyle = icfIndex
                            } label: {
                                VStack(spacing: 3) {
                                    Image(systemName: icfIndex == 0 ? "rectangle.split.1x2" : "rectangle.inset.filled")
                                        .font(.system(size: 20))
                                    Text(icfIndex == 0 ? "无缝" : "留白")
                                        .font(.system(size: 8))
                                }
                                .foregroundStyle(icfTemplateStyle == icfIndex ? .black : .white)
                                .frame(width: 60, height: 60)
                                .background(icfTemplateStyle == icfIndex ? Color.white : Color.white.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                }
            }
            HStack(spacing: 10) {
                Button("保存") { Task { await icfSave() } }
                    .buttonStyle(ICFPrimaryButtonStyle(icfBackground: Color.white, icfForeground: Color.black, icfHeight: 46))
                Button("分享") { icfShare() }
                    .buttonStyle(ICFPrimaryButtonStyle(icfBackground: ICFColors.icfOrange, icfForeground: .black, icfHeight: 46))
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
        }
        .background(Color(icfHex: 0x2A2A2A).ignoresSafeArea())
        .navigationTitle(icfMode.icfTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if icfMode == .icfLong {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(icfIsEditing ? "完成" : "编辑") {
                        icfIsEditing.toggle()
                    }
                    .foregroundStyle(ICFColors.icfOrange)
                }
            }
        }
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbarBackground(ICFColors.icfInk, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .sheet(isPresented: $icfShowShare) {
            ICFShareSheet(icfItems: icfShareItems)
        }
        .alert("长图拼接至少需要2张，不能再删除了", isPresented: $icfShowDeleteAlert) {
            Button("知道了", role: .cancel) {}
        }
        .onAppear {
            icfEnv.icfHidesTabBar = true
            if icfMode == .icfNine {
                icfNineImages = ICFCollageRenderer.icfNineGrid(icfImages.first ?? UIImage())
            } else if icfMode == .icfIrregular {
                icfTemplates = ICFCollageTemplates.icfAll.filter { $0.icfCellCount <= max(2, icfImages.count) }
                icfSelectedTemplate = icfTemplates.first(where: { $0.icfCellCount == min(5, max(2, icfImages.count)) }) ?? icfTemplates.first
                icfRenderIrregular()
            }
        }
    }

    private var icfNineGrid: some View {
        VStack(spacing: 0) {
            ForEach(0..<3, id: \.self) { icfRow in
                HStack(spacing: 0) {
                    ForEach(0..<3, id: \.self) { icfColumn in
                        let icfIndex = icfRow * 3 + icfColumn
                        if icfIndex < icfNineImages.count {
                            Image(uiImage: icfNineImages[icfIndex])
                                .resizable()
                                .aspectRatio(1, contentMode: .fit)
                        } else {
                            Color.black.opacity(0.2).aspectRatio(1, contentMode: .fit)
                        }
                    }
                }
            }
        }
        .padding(12)
    }

    private var icfLongPreview: some View {
        ScrollView {
            VStack(spacing: icfTemplateStyle == 0 ? 0 : 8) {
                ForEach(Array(icfImages.enumerated()), id: \.offset) { icfIndex, icfImage in
                    ZStack(alignment: .topTrailing) {
                        Image(uiImage: icfImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                        if icfIsEditing {
                            Button {
                                icfDeleteImage(icfIndex)
                            } label: {
                                Image(systemName: "trash.fill")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.white)
                                    .frame(width: 26, height: 26)
                                    .background(Color.black.opacity(0.55))
                                    .clipShape(Circle())
                                    .padding(6)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func icfRenderIrregular() {
        guard let icfSelectedTemplate else { return }
        icfRenderedImage = ICFCollageRenderer.icfIrregular(icfImages, icfTemplate: icfSelectedTemplate)
    }

    private func icfDeleteImage(_ icfIndex: Int) {
        guard icfImages.count > 2 else {
            icfShowDeleteAlert = true
            return
        }
        icfImages.remove(at: icfIndex)
    }

    private var icfShareItems: [Any] {
        switch icfMode {
        case .icfNine: icfNineImages
        case .icfIrregular: icfRenderedImage.map { [$0] } ?? []
        case .icfLong: [ICFCollageRenderer.icfLong(icfImages, icfWidth: UIScreen.main.bounds.width - 32, icfGap: icfTemplateStyle == 0 ? 0 : 8)]
        }
    }

    private func icfSave() async {
        guard icfEnv.icfCheckMembershipGate() else { return }
        guard await icfEnv.icfPermissions.icfEnsurePhotoAdd() else { return }
        do {
            switch icfMode {
            case .icfNine:
                guard !icfNineImages.isEmpty else {
                    icfEnv.icfShowToast("保存失败，请稍后重试", icfIsError: true)
                    return
                }
                for icfImage in icfNineImages {
                    try await ICFAlbumStore.icfSaveToPhotoLibrary(icfImage: icfImage, icfLocation: nil)
                }
                icfEnv.icfShowToast("保存操作完成")
            case .icfIrregular:
                guard let icfRenderedImage else {
                    icfEnv.icfShowToast("保存失败，请稍后重试", icfIsError: true)
                    return
                }
                try await ICFAlbumStore.icfSaveToPhotoLibrary(icfImage: icfRenderedImage, icfLocation: nil)
                icfEnv.icfShowToast("保存成功")
            case .icfLong:
                let icfLong = ICFCollageRenderer.icfLong(icfImages, icfWidth: UIScreen.main.bounds.width - 32, icfGap: icfTemplateStyle == 0 ? 0 : 8)
                try await ICFAlbumStore.icfSaveToPhotoLibrary(icfImage: icfLong, icfLocation: nil)
                icfEnv.icfShowToast("保存成功")
            }
        } catch {
            icfEnv.icfShowToast("保存失败，请稍后重试", icfIsError: true)
        }
    }

    private func icfShare() {
        guard icfEnv.icfCheckMembershipGate() else { return }
        icfShowShare = true
    }
}
