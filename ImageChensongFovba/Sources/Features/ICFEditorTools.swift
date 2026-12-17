// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI
import UIKit

struct ICFToolHost: View {
    @Environment(\.dismiss) private var icfDismiss
    let icfTool: ICFEditorTool
    let icfImage: UIImage
    var icfOnApply: (UIImage) -> Void
    var icfOnClose: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    icfOnClose()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                }
                Spacer()
                Text(icfTool.icfTitle)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
            .background(ICFColors.icfInk)
            Group {
                switch icfTool {
                case .icfCrop:
                    ICFCropTool(icfImage: icfImage, icfOnApply: icfOnApply)
                case .icfHeal:
                    ICFBrushTool(icfImage: icfImage, icfTool: .icfHeal, icfOnApply: icfOnApply)
                case .icfMosaic:
                    ICFBrushTool(icfImage: icfImage, icfTool: .icfMosaic, icfOnApply: icfOnApply)
                case .icfRepair:
                    ICFRepairTool(icfImage: icfImage, icfOnApply: icfOnApply)
                case .icfBlur:
                    ICFBlurTool(icfImage: icfImage, icfOnApply: icfOnApply)
                case .icfCutout:
                    ICFCutoutTool(icfImage: icfImage, icfOnApply: icfOnApply)
                }
            }
        }
        .background(ICFColors.icfInk.ignoresSafeArea())
    }
}

struct ICFCropTool: View {
    let icfImage: UIImage
    var icfOnApply: (UIImage) -> Void

    @State private var icfRatioIndex = 0
    @State private var icfRotation = 0
    @State private var icfFlipH = false
    @State private var icfFlipV = false
    @State private var icfQuad: [CGPoint] = [
        CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 1)
    ]
    @State private var icfHasPerspective = false

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { icfProxy in
                let icfRect = icfAspectFitRect(icfImage.size, in: CGRect(origin: .zero, size: icfProxy.size).insetBy(dx: 18, dy: 18))
                ZStack {
                    Image(uiImage: icfImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: icfRect.width, height: icfRect.height)
                        .position(x: icfRect.midX, y: icfRect.midY)
                    Path { icfPath in
                        guard icfQuad.count == 4 else { return }
                        icfPath.move(to: icfPoint(icfQuad[0], icfRect))
                        for icfIndex in 1..<4 {
                            icfPath.addLine(to: icfPoint(icfQuad[icfIndex], icfRect))
                        }
                        icfPath.closeSubpath()
                    }
                    .stroke(Color.white, lineWidth: 1)
                    ForEach(0..<4, id: \.self) { icfIndex in
                        Circle()
                            .fill(Color.white)
                            .frame(width: 14, height: 14)
                            .position(icfPoint(icfQuad[icfIndex], icfRect))
                            .gesture(
                                DragGesture()
                                    .onChanged { icfValue in
                                        let icfX = (icfValue.location.x - icfRect.minX) / max(icfRect.width, 1)
                                        let icfY = (icfValue.location.y - icfRect.minY) / max(icfRect.height, 1)
                                        icfQuad[icfIndex] = CGPoint(x: min(1, max(0, icfX)), y: min(1, max(0, icfY)))
                                        icfHasPerspective = true
                                    }
                            )
                    }
                }
            }
            .frame(maxHeight: .infinity)
            .background(Color(icfHex: 0x151412))
            VStack(spacing: 10) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(0..<ICFImageEngine.icfCropRatios.count, id: \.self) { icfIndex in
                            Button {
                                icfRatioIndex = icfIndex
                            } label: {
                                Text(ICFImageEngine.icfCropRatios[icfIndex].0)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(icfRatioIndex == icfIndex ? .black : .white)
                                    .padding(.horizontal, 10)
                                    .frame(height: 30)
                                    .background(icfRatioIndex == icfIndex ? Color.white : Color.white.opacity(0.08))
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 12)
                }
                HStack(spacing: 22) {
                    icfToolButton("rotate.left") { icfRotation = (icfRotation + 270) % 360 }
                    icfToolButton("rotate.right") { icfRotation = (icfRotation + 90) % 360 }
                    icfToolButton("arrow.left.and.right.righttriangle.left.righttriangle.right") { icfFlipH.toggle() }
                    icfToolButton("arrow.up.and.down.righttriangle.up.righttriangle.down") { icfFlipV.toggle() }
                    Button("重置") {
                        icfQuad = [CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 1)]
                        icfHasPerspective = false
                    }
                    .font(.system(size: 11))
                    .foregroundStyle(ICFColors.icfOrange)
                    Button("确定") {
                        let icfResult = ICFImageEngine.icfCrop(
                            icfImage,
                            icfRatioIndex: icfRatioIndex,
                            icfRotation: icfRotation,
                            icfFlipH: icfFlipH,
                            icfFlipV: icfFlipV,
                            icfQuad: icfQuad,
                            icfHasPerspective: icfHasPerspective
                        )
                        icfOnApply(icfResult)
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 14)
                    .frame(height: 32)
                    .background(ICFColors.icfOrange)
                    .clipShape(Capsule())
                }
                .padding(.bottom, 10)
            }
            .padding(.top, 6)
        }
    }

    private func icfPoint(_ icfNormalized: CGPoint, _ icfRect: CGRect) -> CGPoint {
        CGPoint(x: icfRect.minX + icfNormalized.x * icfRect.width, y: icfRect.minY + icfNormalized.y * icfRect.height)
    }

    private func icfAspectFitRect(_ icfImageSize: CGSize, in icfBounds: CGRect) -> CGRect {
        guard icfImageSize.width > 0, icfImageSize.height > 0 else { return icfBounds }
        let icfScale = min(icfBounds.width / icfImageSize.width, icfBounds.height / icfImageSize.height)
        let icfSize = CGSize(width: icfImageSize.width * icfScale, height: icfImageSize.height * icfScale)
        return CGRect(x: icfBounds.midX - icfSize.width / 2, y: icfBounds.midY - icfSize.height / 2, width: icfSize.width, height: icfSize.height)
    }

    private func icfToolButton(_ icfSymbol: String, icfAction: @escaping () -> Void) -> some View {
        Button(action: icfAction) {
            Image(systemName: icfSymbol)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }
}

struct ICFBrushTool: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    let icfImage: UIImage
    let icfTool: ICFEditorTool
    var icfOnApply: (UIImage) -> Void

    @State private var icfStrokes: [ICFBrushStroke] = []
    @State private var icfRedoStrokes: [ICFBrushStroke] = []
    @State private var icfIsEraser = false
    @State private var icfBrushWidth: CGFloat = 30
    @State private var icfPattern = 1

    var body: some View {
        VStack(spacing: 0) {
            ICFBrushPad(
                icfImage: icfImage,
                icfStrokes: $icfStrokes,
                icfBrushWidth: icfBrushWidth,
                icfIsEraser: icfIsEraser
            )
            .frame(maxHeight: .infinity)
            if icfTool == .icfMosaic {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(0..<ICFImageEngine.icfMosaicPatternTitles.count, id: \.self) { icfIndex in
                            Button {
                                if icfIndex > 0 { icfPattern = icfIndex }
                            } label: {
                                VStack(spacing: 3) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 7)
                                            .fill(Color.white.opacity(icfIndex == 0 ? 0.03 : 0.1))
                                        if icfIndex > 0 {
                                            Image(systemName: ["", "circle.grid.3x3.fill", "square.grid.2x2", "line.diagonal", "sparkles", "water.waves", "square.grid.3x3.topleft.filled", "circle.hexagongrid"][icfIndex])
                                                .font(.system(size: 18, weight: .light))
                                                .foregroundStyle(.white.opacity(0.8))
                                        }
                                    }
                                    .frame(width: 48, height: 48)
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 7)
                                            .stroke(icfPattern == icfIndex ? ICFColors.icfOrange : Color.clear, lineWidth: 2)
                                    }
                                    Text(ICFImageEngine.icfMosaicPatternTitles[icfIndex])
                                        .font(.system(size: 8))
                                        .foregroundStyle(.white.opacity(0.5))
                                }
                            }
                            .buttonStyle(.plain)
                            .disabled(icfIndex == 0)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                }
            }
            VStack(spacing: 6) {
                HStack(spacing: 10) {
                    Button {
                        icfIsEraser = false
                    } label: {
                        Text("画笔")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(!icfIsEraser ? .black : .white)
                            .padding(.horizontal, 12)
                            .frame(height: 30)
                            .background(!icfIsEraser ? Color.white : Color.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                    Button {
                        icfIsEraser = true
                    } label: {
                        Text("橡皮")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(icfIsEraser ? .black : .white)
                            .padding(.horizontal, 12)
                            .frame(height: 30)
                            .background(icfIsEraser ? Color.white : Color.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                    HStack(spacing: 4) {
                        Image(systemName: "paintbrush.pointed")
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.5))
                        Slider(value: $icfBrushWidth, in: 4...100)
                            .tint(ICFColors.icfOrange)
                    }
                    Button {
                        if let icfLast = icfStrokes.popLast() {
                            icfRedoStrokes.append(icfLast)
                        }
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 13))
                            .foregroundStyle(icfStrokes.isEmpty ? .white.opacity(0.2) : .white)
                    }
                    .disabled(icfStrokes.isEmpty)
                    Button {
                        if let icfLast = icfRedoStrokes.popLast() {
                            icfStrokes.append(icfLast)
                        }
                    } label: {
                        Image(systemName: "arrow.uturn.forward")
                            .font(.system(size: 13))
                            .foregroundStyle(icfRedoStrokes.isEmpty ? .white.opacity(0.2) : .white)
                    }
                    .disabled(icfRedoStrokes.isEmpty)
                    Button("确定") {
                        let icfResult: UIImage
                        if icfTool == .icfMosaic {
                            icfResult = ICFImageEngine.icfMosaic(icfImage, icfStrokes: icfStrokes, icfPattern: icfPattern)
                        } else {
                            icfResult = ICFImageEngine.icfHeal(icfImage, icfStrokes: icfStrokes)
                        }
                        icfOnApply(icfResult)
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                    .background(ICFColors.icfOrange)
                    .clipShape(Capsule())
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
            }
            .padding(.top, 4)
        }
    }
}

struct ICFBrushPad: View {
    let icfImage: UIImage
    @Binding var icfStrokes: [ICFBrushStroke]
    let icfBrushWidth: CGFloat
    let icfIsEraser: Bool

    @State private var icfCurrent: ICFBrushStroke?

    var body: some View {
        GeometryReader { icfProxy in
            let icfRect = icfAspectFitRect(icfImage.size, in: CGRect(origin: .zero, size: icfProxy.size).insetBy(dx: 10, dy: 10))
            ZStack {
                Color(icfHex: 0x151412)
                Image(uiImage: icfImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: icfRect.width, height: icfRect.height)
                    .position(x: icfRect.midX, y: icfRect.midY)
                Canvas { icfContext, _ in
                    for icfStroke in icfStrokes + (icfCurrent.map { [$0] } ?? []) {
                        guard let icfFirst = icfStroke.icfPoints.first else { continue }
                        var icfPath = Path()
                        icfPath.move(to: CGPoint(x: icfRect.minX + icfFirst.x * icfRect.width, y: icfRect.minY + icfFirst.y * icfRect.height))
                        for icfPoint in icfStroke.icfPoints.dropFirst() {
                            icfPath.addLine(to: CGPoint(x: icfRect.minX + icfPoint.x * icfRect.width, y: icfRect.minY + icfPoint.y * icfRect.height))
                        }
                        icfContext.stroke(
                            icfPath,
                            with: .color(icfStroke.icfIsEraser ? Color.black.opacity(0.25) : Color.white.opacity(0.55)),
                            style: StrokeStyle(lineWidth: icfStroke.icfWidth * icfRect.width, lineCap: .round, lineJoin: .round)
                        )
                    }
                }
                .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { icfValue in
                        let icfPoint = CGPoint(
                            x: min(1, max(0, (icfValue.location.x - icfRect.minX) / max(icfRect.width, 1))),
                            y: min(1, max(0, (icfValue.location.y - icfRect.minY) / max(icfRect.height, 1)))
                        )
                        if icfCurrent == nil {
                            icfCurrent = ICFBrushStroke(
                                icfPoints: [icfPoint],
                                icfWidth: icfBrushWidth / max(icfRect.width, 1),
                                icfIsEraser: icfIsEraser
                            )
                        } else {
                            icfCurrent?.icfPoints.append(icfPoint)
                        }
                    }
                    .onEnded { _ in
                        if let icfCurrent {
                            icfStrokes.append(icfCurrent)
                        }
                        icfCurrent = nil
                    }
            )
        }
    }

    private func icfAspectFitRect(_ icfImageSize: CGSize, in icfBounds: CGRect) -> CGRect {
        guard icfImageSize.width > 0, icfImageSize.height > 0 else { return icfBounds }
        let icfScale = min(icfBounds.width / icfImageSize.width, icfBounds.height / icfImageSize.height)
        let icfSize = CGSize(width: icfImageSize.width * icfScale, height: icfImageSize.height * icfScale)
        return CGRect(x: icfBounds.midX - icfSize.width / 2, y: icfBounds.midY - icfSize.height / 2, width: icfSize.width, height: icfSize.height)
    }
}

struct ICFRepairTool: View {
    let icfImage: UIImage
    var icfOnApply: (UIImage) -> Void
    @State private var icfRepaired: UIImage?
    @State private var icfDivider: CGFloat = 0.5

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { icfProxy in
                ZStack {
                    if let icfRepaired {
                        Image(uiImage: icfImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: icfProxy.size.width, height: icfProxy.size.height)
                        Image(uiImage: icfRepaired)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: icfProxy.size.width, height: icfProxy.size.height)
                            .mask(alignment: .leading) {
                                Rectangle().frame(width: icfProxy.size.width * icfDivider)
                            }
                        Rectangle()
                            .fill(Color.white)
                            .frame(width: 1.5)
                            .overlay(alignment: .center) {
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 22, height: 22)
                                    .overlay {
                                        Image(systemName: "arrow.left.and.right")
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundStyle(.black)
                                    }
                            }
                            .position(x: icfProxy.size.width * icfDivider, y: icfProxy.size.height / 2)
                            .gesture(
                                DragGesture()
                                    .onChanged { icfValue in
                                        icfDivider = min(1, max(0, icfValue.location.x / max(icfProxy.size.width, 1)))
                                    }
                            )
                        VStack {
                            HStack {
                                Text("修复前")
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 7).padding(.vertical, 3)
                                    .background(Color.black.opacity(0.45)).clipShape(Capsule())
                                Spacer()
                                Text("修复后")
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 7).padding(.vertical, 3)
                                    .background(ICFColors.icfOrange).clipShape(Capsule())
                            }
                            .padding(12)
                            Spacer()
                        }
                    } else {
                        ProgressView("正在修复").tint(.white).foregroundStyle(.white)
                    }
                }
            }
            Button("使用修复结果") {
                if let icfRepaired { icfOnApply(icfRepaired) }
            }
            .buttonStyle(ICFPrimaryButtonStyle(icfBackground: ICFColors.icfOrange, icfForeground: .black, icfHeight: 46))
            .padding(16)
        }
        .task {
            let icfSmall = ICFImageTool.icfResized(icfImage, icfMaxDimension: 1800)
            icfRepaired = ICFImageEngine.icfQualityRepair(icfSmall)
        }
    }
}

struct ICFBlurTool: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    let icfImage: UIImage
    var icfOnApply: (UIImage) -> Void
    @State private var icfStrength: Double = 5
    @State private var icfPreview: UIImage?
    @State private var icfFailed = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Color(icfHex: 0x151412)
                if let icfPreview {
                    Image(uiImage: icfPreview)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                } else if icfFailed {
                    Text("未识别到人物，请换一张照片")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.6))
                } else {
                    ProgressView().tint(.white)
                }
            }
            .frame(maxHeight: .infinity)
            VStack(spacing: 8) {
                HStack {
                    Text("虚化强度")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.6))
                    Slider(value: $icfStrength, in: 1...20)
                        .tint(ICFColors.icfOrange)
                    Text("\(Int(icfStrength * 2))")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 24)
                }
                .padding(.horizontal, 14)
                HStack(spacing: 14) {
                    Button("重置") {
                        icfStrength = 5
                    }
                    .font(.system(size: 12))
                    .foregroundStyle(.white)
                    Button("使用虚化") {
                        if let icfPreview { icfOnApply(icfPreview) }
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 18)
                    .frame(height: 36)
                    .background(ICFColors.icfOrange)
                    .clipShape(Capsule())
                }
                .padding(.bottom, 12)
            }
        }
        .task { await icfRender() }
        .onChange(of: icfStrength) { _ in
            Task { await icfRender() }
        }
    }

    private func icfRender() async {
        try? await Task.sleep(nanoseconds: 150_000_000)
        let icfSmall = ICFImageTool.icfResized(icfImage, icfMaxDimension: 1200)
        do {
            let icfResult = try ICFImageEngine.icfBlurBackground(icfSmall, icfStrength: icfStrength)
            icfPreview = icfResult
            icfFailed = false
        } catch {
            icfFailed = true
            icfPreview = nil
        }
    }
}

struct ICFCutoutTool: View {
    let icfImage: UIImage
    var icfOnApply: (UIImage) -> Void
    @State private var icfPreview: UIImage?
    @State private var icfFailed = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                ICFCheckerboard()
                if let icfPreview {
                    Image(uiImage: icfPreview)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                } else if icfFailed {
                    Text("未识别到人物，请换一张照片")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.7))
                } else {
                    ProgressView().tint(.white)
                }
            }
            .frame(maxHeight: .infinity)
            Button("使用抠图结果") {
                if let icfPreview { icfOnApply(icfPreview) }
            }
            .buttonStyle(ICFPrimaryButtonStyle(icfBackground: ICFColors.icfOrange, icfForeground: .black, icfHeight: 46))
            .padding(16)
        }
        .task {
            let icfSmall = ICFImageTool.icfResized(icfImage, icfMaxDimension: 1400)
            do {
                icfPreview = try ICFImageEngine.icfCutout(icfSmall)
                icfFailed = false
            } catch {
                icfFailed = true
            }
        }
    }
}

struct ICFCheckerboard: View {
    var body: some View {
        Canvas { icfContext, icfSize in
            let icfCell: CGFloat = 12
            for icfRow in 0..<Int(ceil(icfSize.height / icfCell)) {
                for icfColumn in 0..<Int(ceil(icfSize.width / icfCell)) {
                    let icfIsLight = (icfRow + icfColumn) % 2 == 0
                    icfContext.fill(
                        Path(CGRect(x: CGFloat(icfColumn) * icfCell, y: CGFloat(icfRow) * icfCell, width: icfCell, height: icfCell)),
                        with: .color(icfIsLight ? Color.white.opacity(0.16) : Color.black.opacity(0.2))
                    )
                }
            }
        }
        .ignoresSafeArea()
    }
}
