// Architecture: MVIStateMachine
// Layer: Data
import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation
import UIKit
import Vision

struct ICFAdjustmentValues: Equatable {
    var icfBrightness: Double = 0
    var icfContrast: Double = 1
    var icfSaturation: Double = 1
    var icfExposure: Double = 0
    var icfSharpen: Double = 0
    var icfHue: Double = 0
    var icfShadows: Double = 0
    var icfVibrance: Double = 1

    var icfIsDefault: Bool {
        icfBrightness == 0 && icfContrast == 1 && icfSaturation == 1 && icfExposure == 0 &&
        icfSharpen == 0 && icfHue == 0 && icfShadows == 0 && icfVibrance == 1
    }
}

struct ICFBackgroundState: Equatable {
    var icfRatioIndex: Int = 0
    var icfColorIndex: Int = 0
    var icfMode: Int = 0 // 0 = solid, 1 = blurred, 2 = eyedropper
    var icfColor: UIColor = .white
    var icfScale: CGFloat = 1
    var icfRotation: Double = 0
    var icfMirror = false
    var icfIsApplied = false
}

struct ICFBrushStroke: Identifiable, Equatable {
    let id = UUID()
    var icfPoints: [CGPoint]
    var icfWidth: CGFloat
    var icfIsEraser = false
}

struct ICFCropState: Equatable {
    var icfRatioIndex: Int = 0
    var icfRotation: Int = 0
    var icfFlipH = false
    var icfFlipV = false
    var icfQuad: [CGPoint] = [
        CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0),
        CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 1)
    ]
    var icfHasPerspective = false
}

enum ICFImageEngine {
    static let icfCropRatios: [(String, CGFloat?)] = [
        ("原图", nil), ("自由", nil), ("1:1", 1), ("2:3", 2.0 / 3.0), ("3:4", 3.0 / 4.0),
        ("4:5", 4.0 / 5.0), ("9:16", 9.0 / 16.0), ("3:2", 3.0 / 2.0), ("4:3", 4.0 / 3.0),
        ("5:4", 5.0 / 4.0), ("16:9", 16.0 / 9.0)
    ]

    static let icfBackgroundRatios: [(String, CGFloat?)] = [
        ("原图", nil), ("1:1", 1), ("2:3", 2.0 / 3.0), ("3:4", 3.0 / 4.0), ("4:5", 4.0 / 5.0),
        ("9:16", 9.0 / 16.0), ("3:2", 3.0 / 2.0), ("4:3", 4.0 / 3.0), ("5:4", 5.0 / 4.0), ("16:9", 16.0 / 9.0)
    ]

    static let icfBackgroundColors: [UIColor] = [
        .white, .black,
        UIColor(red: 1.0, green: 0.196, blue: 0.196, alpha: 1),
        UIColor(red: 1.0, green: 0.541, blue: 0.196, alpha: 1),
        UIColor(red: 1.0, green: 0.882, blue: 0.196, alpha: 1),
        UIColor(red: 0.6, green: 1.0, blue: 0.196, alpha: 1),
        UIColor(red: 0.196, green: 1.0, blue: 0.718, alpha: 1)
    ]

    static let icfMosaicPatternTitles = ["", "圆点", "格纹", "斜纹", "星光", "波纹", "方块", "碎彩"]

    private static func icfContext() -> CIContext {
        CIContext(options: [.useSoftwareRenderer: false, .cacheIntermediates: false])
    }

    static func icfRender(
        icfBase: UIImage,
        icfAdjustments: ICFAdjustmentValues,
        icfBeauty: ICFBeautyState,
        icfBackground: ICFBackgroundState
    ) -> UIImage {
        var icfCurrent = icfApplyAdjustments(icfBase, icfAdjustments)
        icfCurrent = icfApplyBeauty(icfCurrent, icfBeauty)
        if icfBackground.icfIsApplied {
            icfCurrent = icfApplyBackground(icfCurrent, icfBackground)
        }
        return icfCurrent
    }

    static func icfApplyAdjustments(_ icfImage: UIImage, _ icfValues: ICFAdjustmentValues) -> UIImage {
        guard !icfValues.icfIsDefault, let icfInput = CIImage(image: icfImage) else { return icfImage }
        var icfCurrent = icfInput
        if icfValues.icfExposure != 0, let icfFilter = CIFilter(name: "CIExposureAdjust") {
            icfFilter.setValue(icfCurrent, forKey: kCIInputImageKey)
            icfFilter.setValue(icfValues.icfExposure, forKey: kCIInputEVKey)
            if let icfOutput = icfFilter.outputImage { icfCurrent = icfOutput }
        }
        if let icfFilter = CIFilter(name: "CIColorControls") {
            icfFilter.setValue(icfCurrent, forKey: kCIInputImageKey)
            icfFilter.setValue(icfValues.icfBrightness, forKey: kCIInputBrightnessKey)
            icfFilter.setValue(icfValues.icfContrast, forKey: kCIInputContrastKey)
            icfFilter.setValue(icfValues.icfSaturation, forKey: kCIInputSaturationKey)
            if let icfOutput = icfFilter.outputImage { icfCurrent = icfOutput }
        }
        if icfValues.icfHue != 0, let icfFilter = CIFilter(name: "CIHueAdjust") {
            icfFilter.setValue(icfCurrent, forKey: kCIInputImageKey)
            icfFilter.setValue(icfValues.icfHue * .pi / 180.0, forKey: kCIInputAngleKey)
            if let icfOutput = icfFilter.outputImage { icfCurrent = icfOutput }
        }
        if icfValues.icfShadows != 0, let icfFilter = CIFilter(name: "CIHighlightShadowAdjust") {
            icfFilter.setValue(icfCurrent, forKey: kCIInputImageKey)
            icfFilter.setValue(icfValues.icfShadows, forKey: "inputShadowAmount")
            if let icfOutput = icfFilter.outputImage { icfCurrent = icfOutput }
        }
        if icfValues.icfVibrance != 1, let icfFilter = CIFilter(name: "CIVibrance") {
            icfFilter.setValue(icfCurrent, forKey: kCIInputImageKey)
            icfFilter.setValue(icfValues.icfVibrance - 1, forKey: "inputAmount")
            if let icfOutput = icfFilter.outputImage { icfCurrent = icfOutput }
        }
        if icfValues.icfSharpen != 0, let icfFilter = CIFilter(name: "CISharpenLuminance") {
            icfFilter.setValue(icfCurrent, forKey: kCIInputImageKey)
            icfFilter.setValue(icfValues.icfSharpen, forKey: kCIInputSharpnessKey)
            if let icfOutput = icfFilter.outputImage { icfCurrent = icfOutput }
        }
        return icfUIImage(icfCurrent, icfExtent: icfInput.extent) ?? icfImage
    }

    static func icfApplyBeauty(_ icfImage: UIImage, _ icfState: ICFBeautyState) -> UIImage {
        guard icfState.icfHasAnyEffect else { return icfImage }
        var icfCurrent = icfImage
        let icfContext = icfContext()
        let icfPreset = ICFBeautyCatalog.icfPresets.first(where: { $0.id == icfState.icfPresetID })

        var icfSmooth = icfState.icfSkinValues["skin_smooth"] ?? 0
        var icfWhiten = icfState.icfSkinValues["skin_whiten"] ?? 0
        var icfRosy = icfState.icfSkinValues["skin_rosy"] ?? 0
        var icfSharpen = icfState.icfSkinValues["skin_sharpen"] ?? 0
        let icfEyes = icfState.icfSkinValues["skin_eyes"] ?? 0
        let icfEnhance = icfState.icfSkinValues["skin_enhance"] ?? 0
        var icfFaceWarp: (CGPoint, CGFloat, CGFloat)? = nil

        if let icfPreset, icfPreset.id != "preset_original" {
            switch icfPreset.icfFilterType {
            case 0: icfSmooth = max(icfSmooth, 0.35); icfWhiten = max(icfWhiten, 0.2)
            case 1: icfSmooth = max(icfSmooth, 0.48); icfWhiten = max(icfWhiten, 0.28); icfRosy = max(icfRosy, 0.3)
            case 2: icfSmooth = max(icfSmooth, 0.6); icfWhiten = max(icfWhiten, 0.42); icfFaceWarp = (CGPoint(x: 0.5, y: 0.46), 0.2, 0.28)
            default: icfSmooth = max(icfSmooth, 0.3); icfWhiten = max(icfWhiten, 0.62); icfSharpen = max(icfSharpen, 0.15)
            }
        }

        if let icfActive = icfState.icfActiveEffectID, icfActive.hasPrefix("face_"),
           let icfValue = icfState.icfFaceValues[icfActive], abs(icfValue) > 0.001 {
            let icfCenters: [String: CGPoint] = [
                "face_eye": CGPoint(x: 0.5, y: 0.42),
                "face_slim": CGPoint(x: 0.38, y: 0.55),
                "face_cheek": CGPoint(x: 0.3, y: 0.5),
                "face_chin": CGPoint(x: 0.5, y: 0.72),
                "face_jaw": CGPoint(x: 0.5, y: 0.65),
                "face_small": CGPoint(x: 0.5, y: 0.5),
                "face_nose": CGPoint(x: 0.5, y: 0.48),
                "face_forehead": CGPoint(x: 0.5, y: 0.25),
                "face_mouth": CGPoint(x: 0.5, y: 0.62),
                "face_philtrum": CGPoint(x: 0.5, y: 0.56),
                "face_longnose": CGPoint(x: 0.5, y: 0.5),
                "face_eyespan": CGPoint(x: 0.5, y: 0.4),
                "face_smile": CGPoint(x: 0.5, y: 0.62),
                "face_eyeangle": CGPoint(x: 0.5, y: 0.4),
                "face_corner": CGPoint(x: 0.42, y: 0.42)
            ]
            let icfCenter = icfCenters[icfActive] ?? CGPoint(x: 0.5, y: 0.5)
            let icfRadius = icfImage.size.width * 0.24
            let icfScale = CGFloat(icfValue) * (icfActive == "face_eye" || icfActive == "face_slim" ? 0.7 : 0.45)
            icfFaceWarp = (icfCenter, icfScale, icfRadius)
        }

        if let icfFaceWarp, let icfInput = CIImage(image: icfCurrent) {
            if let icfFilter = CIFilter(name: "CIBumpDistortion") {
                icfFilter.setValue(icfInput, forKey: kCIInputImageKey)
                icfFilter.setValue(CIVector(x: icfInput.extent.width * icfFaceWarp.0.x,
                                            y: icfInput.extent.height * (1 - icfFaceWarp.0.y)),
                                     forKey: kCIInputCenterKey)
                icfFilter.setValue(icfFaceWarp.2, forKey: kCIInputRadiusKey)
                icfFilter.setValue(icfFaceWarp.1, forKey: kCIInputScaleKey)
                if let icfOutput = icfFilter.outputImage,
                   let icfRendered = icfContext.createCGImage(icfOutput, from: icfInput.extent) {
                    icfCurrent = UIImage(cgImage: icfRendered, scale: 1, orientation: .up)
                }
            }
        }

        if icfSmooth > 0.001, let icfInput = CIImage(image: icfCurrent), let icfBlur = CIFilter(name: "CIGaussianBlur") {
            icfBlur.setValue(icfInput.clampedToExtent(), forKey: kCIInputImageKey)
            icfBlur.setValue(icfSmooth * 9.0, forKey: kCIInputRadiusKey)
            guard let icfBlurred = icfBlur.outputImage?.cropped(to: icfInput.extent) else { return icfCurrent }
            guard let icfMix = CIFilter(name: "CIColorMatrix") else { return icfCurrent }
            icfMix.setValue(icfBlurred, forKey: kCIInputImageKey)
            icfMix.setValue(CIVector(x: 0, y: 0, z: 0, w: icfSmooth * 0.55), forKey: "inputAVector")
            if let icfAlphaImage = icfMix.outputImage,
               let icfRendered = icfContext.createCGImage(icfAlphaImage.composited(over: icfInput), from: icfInput.extent) {
                icfCurrent = UIImage(cgImage: icfRendered, scale: 1, orientation: .up)
            }
        }

        if let icfInput = CIImage(image: icfCurrent), let icfFilter = CIFilter(name: "CIColorControls") {
            var icfBrightness = 0.0
            var icfSaturation = 1.0
            var icfContrast = 1.0
            if icfWhiten > 0.001 {
                icfBrightness += icfWhiten * 0.1
                icfContrast += icfWhiten * 0.04
            }
            if icfEyes > 0.001 { icfBrightness += icfEyes * 0.04 }
            if icfEnhance > 0.001 { icfSaturation += icfEnhance * 0.25; icfContrast += icfEnhance * 0.08 }
            if icfRosy > 0.001 { icfSaturation += icfRosy * 0.12 }
            if icfSharpen > 0.001 { icfContrast += icfSharpen * 0.06 }
            icfFilter.setValue(icfInput, forKey: kCIInputImageKey)
            icfFilter.setValue(icfBrightness, forKey: kCIInputBrightnessKey)
            icfFilter.setValue(icfSaturation, forKey: kCIInputSaturationKey)
            icfFilter.setValue(icfContrast, forKey: kCIInputContrastKey)
            if let icfOutput = icfFilter.outputImage,
               let icfRendered = icfContext.createCGImage(icfOutput, from: icfInput.extent) {
                icfCurrent = UIImage(cgImage: icfRendered, scale: 1, orientation: .up)
            }
        }

        if icfRosy > 0.001, let icfInput = CIImage(image: icfCurrent), let icfTemp = CIFilter(name: "CITemperatureAndTint") {
            icfTemp.setValue(icfInput, forKey: kCIInputImageKey)
            icfTemp.setValue(CIVector(x: 6200 + icfRosy * 1400, y: 0), forKey: "inputNeutral")
            icfTemp.setValue(CIVector(x: 6500, y: 0), forKey: "inputTargetNeutral")
            if let icfOutput = icfTemp.outputImage,
               let icfRendered = icfContext.createCGImage(icfOutput, from: icfInput.extent) {
                icfCurrent = UIImage(cgImage: icfRendered, scale: 1, orientation: .up)
            }
        }

        if icfState.icfFilterID != "filter_0", icfState.icfFilterStrength > 0.001,
           let icfInput = CIImage(image: icfCurrent) {
            let icfFilterIndex = Int(icfState.icfFilterID.replacingOccurrences(of: "filter_", with: "")) ?? 0
            let icfFilterName: String
            switch icfFilterIndex {
            case 1, 11: icfFilterName = "CIPhotoEffectChrome"
            case 2, 10: icfFilterName = "CIPhotoEffectFade"
            case 3: icfFilterName = "CIPhotoEffectTransfer"
            case 4: icfFilterName = "CIPhotoEffectInstant"
            case 5: icfFilterName = "CIPhotoEffectProcess"
            case 6: icfFilterName = "CIPhotoEffectMono"
            case 7: icfFilterName = "CIPhotoEffectVivid"
            case 8: icfFilterName = "CIPhotoEffectTransfer"
            case 9: icfFilterName = "CIPhotoEffectInstant"
            case 12: icfFilterName = "CIPhotoEffectFade"
            case 13: icfFilterName = "CIPhotoEffectVivid"
            default: icfFilterName = "CIPhotoEffectChrome"
            }
            if let icfColorFilter = CIFilter(name: icfFilterName) {
                icfColorFilter.setValue(icfInput, forKey: kCIInputImageKey)
                if let icfFiltered = icfColorFilter.outputImage,
                   let icfMix = CIFilter(name: "CIDissolveTransition") {
                    icfMix.setValue(icfInput, forKey: kCIInputImageKey)
                    icfMix.setValue(icfFiltered, forKey: kCIInputTargetImageKey)
                    icfMix.setValue(icfState.icfFilterStrength, forKey: kCIInputTimeKey)
                    if let icfOutput = icfMix.outputImage,
                       let icfRendered = icfContext.createCGImage(icfOutput, from: icfInput.extent) {
                        icfCurrent = UIImage(cgImage: icfRendered, scale: 1, orientation: .up)
                    }
                }
            }
        }

        if icfState.icfStickerID != "sticker_original",
           let icfSticker = ICFBeautyCatalog.icfStickers.first(where: { $0.id == icfState.icfStickerID }) {
            icfCurrent = icfApplyEmojiSticker(icfCurrent, icfEmoji: icfSticker.icfName)
        }
        return icfCurrent
    }

    private static func icfApplyEmojiSticker(_ icfImage: UIImage, icfEmoji: String) -> UIImage {
        let icfSize = icfImage.size
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = false
        return UIGraphicsImageRenderer(size: icfSize, format: icfFormat).image { icfContext in
            icfImage.draw(at: .zero)
            let icfFontSize = max(40, icfSize.width * 0.22)
            let icfAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: icfFontSize)
            ]
            let icfTextSize = icfEmoji.size(withAttributes: icfAttributes)
            let icfRect = CGRect(x: icfSize.width - icfTextSize.width - icfSize.width * 0.08,
                                 y: icfSize.height * 0.08,
                                 width: icfTextSize.width, height: icfTextSize.height)
            icfEmoji.draw(in: icfRect, withAttributes: icfAttributes)
        }
    }

    static func icfApplyBackground(_ icfImage: UIImage, _ icfState: ICFBackgroundState) -> UIImage {
        let icfRatio = icfState.icfRatioIndex < icfBackgroundRatios.count ? icfBackgroundRatios[icfState.icfRatioIndex].1 : nil
        let icfSourceSize = icfImage.size
        let icfOutputRatio = icfRatio ?? (icfSourceSize.width / max(icfSourceSize.height, 1))
        let icfCanvasWidth = icfSourceSize.width
        let icfCanvasHeight = max(1, icfCanvasWidth / max(icfOutputRatio, 0.05))
        let icfCanvas = CGSize(width: icfCanvasWidth, height: icfCanvasHeight)
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = true
        return UIGraphicsImageRenderer(size: icfCanvas, format: icfFormat).image { icfContext in
            if icfState.icfMode == 1 {
                let icfBlurred = icfBlurredImage(icfImage, icfRadius: 18)
                let icfFill = icfAspectFillRect(icfBlurred.size, icfTarget: CGRect(origin: .zero, size: icfCanvas))
                icfBlurred.draw(in: icfFill)
            } else {
                icfState.icfColor.setFill()
                icfContext.fill(CGRect(origin: .zero, size: icfCanvas))
            }
            let icfScale = max(0.2, min(2.0, icfState.icfScale))
            let icfForegroundSize = CGSize(width: icfImage.size.width * icfScale, height: icfImage.size.height * icfScale)
            var icfRect = CGRect(
                x: (icfCanvas.width - icfForegroundSize.width) / 2,
                y: (icfCanvas.height - icfForegroundSize.height) / 2,
                width: icfForegroundSize.width,
                height: icfForegroundSize.height
            )
            icfContext.cgContext.saveGState()
            icfContext.cgContext.translateBy(x: icfCanvas.width / 2, y: icfCanvas.height / 2)
            icfContext.cgContext.rotate(by: icfState.icfRotation * .pi / 180)
            if icfState.icfMirror {
                icfContext.cgContext.scaleBy(x: -1, y: 1)
            }
            icfContext.cgContext.translateBy(x: -icfCanvas.width / 2, y: -icfCanvas.height / 2)
            icfRect.origin.x -= icfRect.width * 0
            icfImage.draw(in: icfRect)
            icfContext.cgContext.restoreGState()
        }
    }

    static func icfCrop(
        _ icfImage: UIImage,
        icfRatioIndex: Int,
        icfRotation: Int,
        icfFlipH: Bool,
        icfFlipV: Bool,
        icfQuad: [CGPoint],
        icfHasPerspective: Bool
    ) -> UIImage {
        var icfCurrent = icfImage
        let icfNormalized = ICFCameraRenderer.icfNormalized(icfCurrent)
        if icfRotation != 0 || icfFlipH || icfFlipV {
            let icfFormat = UIGraphicsImageRendererFormat()
            icfFormat.scale = 1
            icfFormat.opaque = true
            let icfRotatedSize = icfRotation % 180 == 0 ? icfNormalized.size : CGSize(width: icfNormalized.size.height, height: icfNormalized.size.width)
            icfCurrent = UIGraphicsImageRenderer(size: icfRotatedSize, format: icfFormat).image { icfContext in
                icfContext.cgContext.translateBy(x: icfRotatedSize.width / 2, y: icfRotatedSize.height / 2)
                icfContext.cgContext.rotate(by: CGFloat(icfRotation) * .pi / 180)
                icfContext.cgContext.scaleBy(x: icfFlipH ? -1 : 1, y: icfFlipV ? -1 : 1)
                icfNormalized.draw(in: CGRect(
                    x: -icfNormalized.size.width / 2, y: -icfNormalized.size.height / 2,
                    width: icfNormalized.size.width, height: icfNormalized.size.height
                ))
            }
        }
        if icfRatioIndex > 1, icfRatioIndex < icfCropRatios.count, let icfRatio = icfCropRatios[icfRatioIndex].1 {
            icfCurrent = icfCenterCrop(icfCurrent, icfRatio: icfRatio)
        }
        if icfHasPerspective, icfQuad.count == 4, let icfInput = CIImage(image: icfCurrent) {
            let icfW = icfInput.extent.width
            let icfH = icfInput.extent.height
            let icfPoints = icfQuad.map { CGPoint(x: $0.x * icfW, y: (1 - $0.y) * icfH) }
            let icfSorted = icfPoints.sorted { $0.y > $1.y }
            if icfSorted.count == 4, let icfFilter = CIFilter(name: "CIPerspectiveTransform") {
                let icfTop = icfSorted.prefix(2).sorted { $0.x < $1.x }
                let icfBottom = icfSorted.suffix(2).sorted { $0.x < $1.x }
                icfFilter.setValue(icfInput, forKey: kCIInputImageKey)
                icfFilter.setValue(CIVector(cgPoint: icfTop[0]), forKey: "inputTopLeft")
                icfFilter.setValue(CIVector(cgPoint: icfTop[1]), forKey: "inputTopRight")
                icfFilter.setValue(CIVector(cgPoint: icfBottom[1]), forKey: "inputBottomRight")
                icfFilter.setValue(CIVector(cgPoint: icfBottom[0]), forKey: "inputBottomLeft")
                if let icfOutput = icfFilter.outputImage,
                   let icfRendered = icfContext().createCGImage(icfOutput, from: icfOutput.extent) {
                    icfCurrent = UIImage(cgImage: icfRendered, scale: 1, orientation: .up)
                }
            }
        }
        return icfCurrent
    }

    static func icfCenterCrop(_ icfImage: UIImage, icfRatio: CGFloat) -> UIImage {
        let icfSize = icfImage.size
        guard icfSize.width > 0, icfSize.height > 0 else { return icfImage }
        let icfCurrentRatio = icfSize.width / icfSize.height
        let icfTargetRect: CGRect
        if icfCurrentRatio > icfRatio {
            let icfWidth = icfSize.height * icfRatio
            icfTargetRect = CGRect(x: (icfSize.width - icfWidth) / 2, y: 0, width: icfWidth, height: icfSize.height)
        } else {
            let icfHeight = icfSize.width / icfRatio
            icfTargetRect = CGRect(x: 0, y: (icfSize.height - icfHeight) / 2, width: icfSize.width, height: icfHeight)
        }
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = true
        return UIGraphicsImageRenderer(size: icfTargetRect.size, format: icfFormat).image { _ in
            icfImage.draw(at: CGPoint(x: -icfTargetRect.origin.x, y: -icfTargetRect.origin.y))
        }
    }

    static func icfMosaic(_ icfImage: UIImage, icfStrokes: [ICFBrushStroke], icfPattern: Int) -> UIImage {
        guard !icfStrokes.isEmpty, icfPattern > 0, icfPattern < icfMosaicPatternTitles.count else { return icfImage }
        let icfMask = icfMaskImage(icfSize: icfImage.size, icfStrokes: icfStrokes)
        let icfPatternImage = icfGeneratePattern(index: icfPattern, size: icfImage.size)
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = true
        return UIGraphicsImageRenderer(size: icfImage.size, format: icfFormat).image { icfContext in
            icfImage.draw(at: .zero)
            if let icfMaskCG = icfMask.cgImage {
                icfContext.cgContext.saveGState()
                icfContext.cgContext.clip(to: CGRect(origin: .zero, size: icfImage.size), mask: icfMaskCG)
                let icfTile = UIColor(patternImage: icfPatternImage)
                icfTile.setFill()
                icfContext.fill(CGRect(origin: .zero, size: icfImage.size))
                icfContext.cgContext.restoreGState()
            }
        }
    }

    static func icfHeal(_ icfImage: UIImage, icfStrokes: [ICFBrushStroke]) -> UIImage {
        guard !icfStrokes.isEmpty else { return icfImage }
        let icfMask = icfMaskImage(icfSize: icfImage.size, icfStrokes: icfStrokes)
        let icfSoft = icfBlurredImage(icfImage, icfRadius: 2.5)
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = true
        return UIGraphicsImageRenderer(size: icfImage.size, format: icfFormat).image { icfContext in
            icfImage.draw(at: .zero)
            if let icfMaskCG = icfMask.cgImage {
                icfContext.cgContext.saveGState()
                icfContext.cgContext.clip(to: CGRect(origin: .zero, size: icfImage.size), mask: icfMaskCG)
                icfSoft.draw(at: .zero)
                icfContext.cgContext.restoreGState()
            }
        }
    }

    static func icfBlurBackground(_ icfImage: UIImage, icfStrength: Double) throws -> UIImage {
        guard let icfInput = CIImage(image: icfImage),
              let icfMask = try icfPersonMask(icfImage: icfImage) else {
            throw ICFAppError.icfService("未识别到人物，请换一张照片")
        }
        let icfBlurred = icfBlurredCIImage(icfInput, icfRadius: max(1, icfStrength * 3))
        guard let icfBlend = CIFilter(name: "CIBlendWithMask") else { throw ICFAppError.icfService("虚化失败") }
        icfBlend.setValue(icfInput, forKey: kCIInputImageKey)
        icfBlend.setValue(icfBlurred, forKey: kCIInputBackgroundImageKey)
        icfBlend.setValue(icfMask, forKey: kCIInputMaskImageKey)
        guard let icfOutput = icfBlend.outputImage,
              let icfRendered = icfContext().createCGImage(icfOutput, from: icfInput.extent) else {
            throw ICFAppError.icfService("虚化失败")
        }
        return UIImage(cgImage: icfRendered, scale: 1, orientation: .up)
    }

    static func icfCutout(_ icfImage: UIImage) throws -> UIImage {
        guard let icfInput = CIImage(image: icfImage),
              let icfMask = try icfPersonMask(icfImage: icfImage) else {
            throw ICFAppError.icfService("未识别到人物，请换一张照片")
        }
        let icfClear = CIImage(color: .clear).cropped(to: icfInput.extent)
        guard let icfBlend = CIFilter(name: "CIBlendWithMask") else { throw ICFAppError.icfService("抠图失败") }
        icfBlend.setValue(icfInput, forKey: kCIInputImageKey)
        icfBlend.setValue(icfClear, forKey: kCIInputBackgroundImageKey)
        icfBlend.setValue(icfMask, forKey: kCIInputMaskImageKey)
        guard let icfOutput = icfBlend.outputImage,
              let icfCG = icfContext().createCGImage(icfOutput, from: icfInput.extent) else {
            throw ICFAppError.icfService("抠图失败")
        }
        return UIImage(cgImage: icfCG, scale: 1, orientation: .up)
    }

    static func icfQualityRepair(_ icfImage: UIImage) -> UIImage {
        guard let icfInput = CIImage(image: icfImage) else { return icfImage }
        var icfCurrent = icfInput
        if let icfFilter = CIFilter(name: "CISharpenLuminance") {
            icfFilter.setValue(icfCurrent, forKey: kCIInputImageKey)
            icfFilter.setValue(0.55, forKey: kCIInputSharpnessKey)
            if let icfOutput = icfFilter.outputImage { icfCurrent = icfOutput }
        }
        if let icfFilter = CIFilter(name: "CINoiseReduction") {
            icfFilter.setValue(icfCurrent, forKey: kCIInputImageKey)
            icfFilter.setValue(0.02, forKey: "inputNoiseLevel")
            icfFilter.setValue(0.4, forKey: kCIInputSharpnessKey)
            if let icfOutput = icfFilter.outputImage { icfCurrent = icfOutput }
        }
        let icfTargetWidth = min(4096, icfImage.size.width * 2)
        let icfScale = icfTargetWidth / max(icfImage.size.width, 1)
        if icfScale > 1, let icfFilter = CIFilter(name: "CILanczosScaleTransform") {
            icfFilter.setValue(icfCurrent, forKey: kCIInputImageKey)
            icfFilter.setValue(icfScale, forKey: kCIInputScaleKey)
            icfFilter.setValue(1.0, forKey: kCIInputAspectRatioKey)
            if let icfOutput = icfFilter.outputImage { icfCurrent = icfOutput }
        }
        return icfUIImage(icfCurrent, icfExtent: icfCurrent.extent) ?? icfImage
    }

    static func icfBlend(_ icfFirst: UIImage, _ icfSecond: UIImage) -> UIImage {
        let icfSize = CGSize(width: max(icfFirst.size.width, icfSecond.size.width), height: max(icfFirst.size.height, icfSecond.size.height))
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = true
        return UIGraphicsImageRenderer(size: icfSize, format: icfFormat).image { _ in
            icfFirst.draw(in: CGRect(origin: .zero, size: icfSize))
            icfSecond.draw(in: CGRect(origin: .zero, size: icfSize), blendMode: .screen, alpha: 0.62)
        }
    }

    static func icfSlim(_ icfImage: UIImage, icfStrength: Double) -> UIImage {
        guard icfStrength > 0.01, let icfInput = CIImage(image: icfImage) else { return icfImage }
        let icfFilter = CIFilter(name: "CIBumpDistortion")
        icfFilter?.setValue(icfInput, forKey: kCIInputImageKey)
        icfFilter?.setValue(CIVector(x: icfInput.extent.width * 0.5, y: icfInput.extent.height * 0.56), forKey: kCIInputCenterKey)
        icfFilter?.setValue(icfInput.extent.width * 0.28, forKey: kCIInputRadiusKey)
        icfFilter?.setValue(-icfStrength / 100.0 * 0.6, forKey: kCIInputScaleKey)
        guard let icfOutput = icfFilter?.outputImage,
              let icfCG = icfContext().createCGImage(icfOutput, from: icfInput.extent) else {
            return icfImage
        }
        return UIImage(cgImage: icfCG, scale: 1, orientation: .up)
    }

    static func icfPersonMask(icfImage: UIImage) throws -> CIImage? {
        guard let icfCG = icfImage.cgImage else { return nil }
        let icfRequest = VNGeneratePersonSegmentationRequest()
        icfRequest.qualityLevel = .accurate
        icfRequest.outputPixelFormat = kCVPixelFormatType_OneComponent8
        let icfHandler = VNImageRequestHandler(cgImage: icfCG, orientation: icfCGOrientation(icfImage.imageOrientation), options: [:])
        try icfHandler.perform([icfRequest])
        guard let icfPixelBuffer = icfRequest.results?.first?.pixelBuffer else { return nil }
        let icfMask = CIImage(cvPixelBuffer: icfPixelBuffer)
        let icfScaleX = CGFloat(icfCG.width) / icfMask.extent.width
        let icfScaleY = CGFloat(icfCG.height) / icfMask.extent.height
        return icfMask.transformed(by: CGAffineTransform(scaleX: icfScaleX, y: icfScaleY))
    }

    private static func icfCGOrientation(_ icfOrientation: UIImage.Orientation) -> CGImagePropertyOrientation {
        switch icfOrientation {
        case .up: .up
        case .down: .down
        case .left: .left
        case .right: .right
        case .upMirrored: .upMirrored
        case .downMirrored: .downMirrored
        case .leftMirrored: .leftMirrored
        case .rightMirrored: .rightMirrored
        @unknown default: .up
        }
    }

    private static func icfMaskImage(icfSize: CGSize, icfStrokes: [ICFBrushStroke]) -> UIImage {
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = true
        return UIGraphicsImageRenderer(size: icfSize, format: icfFormat).image { icfContext in
            UIColor.black.setFill()
            icfContext.fill(CGRect(origin: .zero, size: icfSize))
            for icfStroke in icfStrokes {
                let icfPath = UIBezierPath()
                icfPath.lineCapStyle = .round
                icfPath.lineJoinStyle = .round
                icfPath.lineWidth = icfStroke.icfWidth
                if let icfFirst = icfStroke.icfPoints.first {
                    icfPath.move(to: CGPoint(x: icfFirst.x * icfSize.width, y: icfFirst.y * icfSize.height))
                    for icfPoint in icfStroke.icfPoints.dropFirst() {
                        icfPath.addLine(to: CGPoint(x: icfPoint.x * icfSize.width, y: icfPoint.y * icfSize.height))
                    }
                    if icfStroke.icfPoints.count == 1 {
                        icfPath.addLine(to: CGPoint(x: icfFirst.x * icfSize.width + 0.5, y: icfFirst.y * icfSize.height + 0.5))
                    }
                }
                (icfStroke.icfIsEraser ? UIColor.black : UIColor.white).setStroke()
                icfPath.stroke()
            }
        }
    }

    private static func icfGeneratePattern(index: Int, size: CGSize) -> UIImage {
        let icfTile = CGSize(width: 120, height: 120)
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = true
        let icfColors: [[UIColor]] = [
            [],
            [UIColor(white: 1, alpha: 0.9), UIColor(red: 0.97, green: 0.58, blue: 0.24, alpha: 0.9)],
            [UIColor(red: 0.2, green: 0.22, blue: 0.25, alpha: 0.95), UIColor(red: 0.75, green: 0.78, blue: 0.82, alpha: 0.9)],
            [UIColor(red: 0.95, green: 0.45, blue: 0.45, alpha: 0.95), UIColor(red: 0.99, green: 0.9, blue: 0.65, alpha: 0.9)],
            [UIColor(red: 0.29, green: 0.45, blue: 0.68, alpha: 0.95), UIColor(red: 0.95, green: 0.92, blue: 0.78, alpha: 0.9)],
            [UIColor(red: 0.16, green: 0.55, blue: 0.5, alpha: 0.95), UIColor(red: 0.85, green: 0.95, blue: 0.9, alpha: 0.9)],
            [UIColor(red: 0.45, green: 0.32, blue: 0.6, alpha: 0.95), UIColor(red: 0.95, green: 0.85, blue: 0.98, alpha: 0.9)],
            [UIColor(red: 0.55, green: 0.36, blue: 0.25, alpha: 0.95), UIColor(red: 0.98, green: 0.85, blue: 0.7, alpha: 0.9)]
        ]
        let icfPalette = icfColors[min(max(index, 1), icfColors.count - 1)]
        let icfImage = UIGraphicsImageRenderer(size: icfTile, format: icfFormat).image { icfContext in
            icfPalette[0].setFill()
            icfContext.fill(CGRect(origin: .zero, size: icfTile))
            icfPalette[1].setFill()
            switch index {
            case 1:
                for icfRow in 0..<3 {
                    for icfColumn in 0..<3 {
                        icfContext.cgContext.fillEllipse(in: CGRect(
                            x: CGFloat(icfColumn) * 40 + 10, y: CGFloat(icfRow) * 40 + 10,
                            width: 18, height: 18
                        ))
                    }
                }
            case 2:
                for icfIndex in 0..<3 {
                    icfContext.fill(CGRect(x: CGFloat(icfIndex) * 40, y: 0, width: 16, height: 120))
                    icfContext.fill(CGRect(x: 0, y: CGFloat(icfIndex) * 40, width: 120, height: 16))
                }
            case 3:
                for icfIndex in -3...3 {
                    let icfPath = UIBezierPath()
                    icfPath.move(to: CGPoint(x: CGFloat(icfIndex) * 40, y: 0))
                    icfPath.addLine(to: CGPoint(x: CGFloat(icfIndex) * 40 + 120, y: 120))
                    icfPath.lineWidth = 12
                    icfPalette[1].setStroke()
                    icfPath.stroke()
                }
            case 4:
                for icfIndex in 0..<4 {
                    let icfCenter = CGPoint(x: CGFloat(icfIndex % 2) * 60 + 20, y: CGFloat(icfIndex / 2) * 60 + 20)
                    let icfPath = UIBezierPath()
                    for icfPointIndex in 0..<10 {
                        let icfAngle = Double(icfPointIndex) * .pi / 5 - .pi / 2
                        let icfRadius: CGFloat = icfPointIndex % 2 == 0 ? 18 : 8
                        let icfPoint = CGPoint(x: icfCenter.x + cos(icfAngle) * icfRadius, y: icfCenter.y + sin(icfAngle) * icfRadius)
                        if icfPointIndex == 0 { icfPath.move(to: icfPoint) } else { icfPath.addLine(to: icfPoint) }
                    }
                    icfPath.close()
                    icfPalette[1].setFill()
                    icfPath.fill()
                }
            case 5:
                for icfIndex in 0..<3 {
                    let icfPath = UIBezierPath()
                    icfPath.move(to: CGPoint(x: 0, y: CGFloat(icfIndex) * 40 + 20))
                    icfPath.addQuadCurve(to: CGPoint(x: 120, y: CGFloat(icfIndex) * 40 + 20), controlPoint: CGPoint(x: 60, y: CGFloat(icfIndex) * 40))
                    icfPath.lineWidth = 10
                    icfPalette[1].setStroke()
                    icfPath.stroke()
                }
            case 6:
                for icfRow in 0..<2 {
                    for icfColumn in 0..<2 {
                        icfContext.fill(CGRect(x: CGFloat(icfColumn) * 60 + 8, y: CGFloat(icfRow) * 60 + 8, width: 44, height: 44))
                    }
                }
            default:
                for icfIndex in 0..<24 {
                    let icfRect = CGRect(x: CGFloat(icfIndex % 6) * 20 + 4, y: CGFloat(icfIndex / 6) * 30 + 4, width: 12, height: 20)
                    icfContext.cgContext.setAlpha(0.8)
                    icfContext.fill(icfRect)
                }
            }
        }
        UIGraphicsBeginImageContext(icfTile)
        let icfTiled = UIColor(patternImage: icfImage)
        icfTiled.setFill()
        UIRectFill(CGRect(origin: .zero, size: icfTile))
        let icfResult = UIGraphicsGetImageFromCurrentImageContext() ?? icfImage
        UIGraphicsEndImageContext()
        return icfResult
    }

    static func icfBlurredImage(_ icfImage: UIImage, icfRadius: Double) -> UIImage {
        guard let icfInput = CIImage(image: icfImage) else { return icfImage }
        let icfBlurred = icfBlurredCIImage(icfInput, icfRadius: icfRadius)
        return icfUIImage(icfBlurred.cropped(to: icfInput.extent), icfExtent: icfInput.extent) ?? icfImage
    }

    private static func icfBlurredCIImage(_ icfInput: CIImage, icfRadius: Double) -> CIImage {
        guard let icfFilter = CIFilter(name: "CIGaussianBlur") else { return icfInput }
        icfFilter.setValue(icfInput.clampedToExtent(), forKey: kCIInputImageKey)
        icfFilter.setValue(icfRadius, forKey: kCIInputRadiusKey)
        return icfFilter.outputImage?.cropped(to: icfInput.extent) ?? icfInput
    }

    private static func icfAspectFillRect(_ icfSize: CGSize, icfTarget: CGRect) -> CGRect {
        guard icfSize.width > 0, icfSize.height > 0 else { return icfTarget }
        let icfScale = max(icfTarget.width / icfSize.width, icfTarget.height / icfSize.height)
        let icfResult = CGSize(width: icfSize.width * icfScale, height: icfSize.height * icfScale)
        return CGRect(x: icfTarget.midX - icfResult.width / 2, y: icfTarget.midY - icfResult.height / 2,
                      width: icfResult.width, height: icfResult.height)
    }

    private static func icfUIImage(_ icfImage: CIImage, icfExtent: CGRect) -> UIImage? {
        guard let icfCG = icfContext().createCGImage(icfImage, from: icfExtent) else { return nil }
        return UIImage(cgImage: icfCG, scale: 1, orientation: .up)
    }
}
