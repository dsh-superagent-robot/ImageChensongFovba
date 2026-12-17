// Architecture: MVIStateMachine
// Layer: Data
import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation
import UIKit

struct ICFCameraRenderOptions: Sendable {
    var icfRatio: CGFloat
    var icfBorderIndex: Int
    var icfBackground: String
    var icfColorConfiguration: String
    var icfWatermarkFont: String?
    var icfDate: Date
    var icfWatermarkFormat: Int
    var icfIsVideo: Bool
}

enum ICFCameraRenderer {
    static func icfRender(
        icfImage: UIImage,
        icfCamera: ICFCameraPreset,
        icfOptions: ICFCameraRenderOptions
    ) -> UIImage {
        var icfBase = icfNormalized(icfImage)
        icfBase = icfApplyFilmLook(icfBase, icfCamera: icfCamera, icfOptions: icfOptions)
        if icfOptions.icfBorderIndex >= 0 {
            icfBase = icfApplyPaperBorder(icfBase, icfBorderIndex: icfOptions.icfBorderIndex, icfBackground: icfOptions.icfBackground, icfCamera: icfCamera, icfIsVideo: icfOptions.icfIsVideo)
        }
        icfBase = icfApplyWatermark(
            icfBase,
            icfStyle: icfCamera.icfWatermarkStyle,
            icfFont: icfOptions.icfWatermarkFont,
            icfDate: icfOptions.icfDate,
            icfFormat: icfOptions.icfWatermarkFormat
        )
        return icfBase
    }

    static func icfNormalized(_ icfImage: UIImage) -> UIImage {
        guard icfImage.imageOrientation != .up else { return icfImage }
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = true
        return UIGraphicsImageRenderer(size: icfImage.size, format: icfFormat).image { _ in
            icfImage.draw(in: CGRect(origin: .zero, size: icfImage.size))
        }
    }

    private static func icfApplyFilmLook(
        _ icfImage: UIImage,
        icfCamera: ICFCameraPreset,
        icfOptions: ICFCameraRenderOptions
    ) -> UIImage {
        guard let icfInput = CIImage(image: icfImage) else { return icfImage }
        var icfCurrent = icfInput
        let icfID = icfCamera.id
        let icfContext = CIContext(options: [.useSoftwareRenderer: false])

        var icfSaturation: Float = 0.92
        var icfContrast: Float = 1.03
        var icfBrightness: Float = 0.0
        var icfTemperature: Float = 6100
        var icfVignette: Float = 0.5
        var icfGrain: Float = 0.05

        switch icfID {
        case 1: icfSaturation = 0.88; icfContrast = 1.05; icfTemperature = 6200; icfVignette = 0.65; icfGrain = 0.06
        case 2: icfSaturation = 0.72; icfContrast = 1.12; icfTemperature = 5400; icfVignette = 0.9; icfGrain = 0.1
        case 3: icfSaturation = 1.08; icfContrast = 0.94; icfBrightness = 0.03; icfTemperature = 6500; icfVignette = 0.25; icfGrain = 0.02
        case 4: icfSaturation = 0.62; icfContrast = 1.18; icfTemperature = 5800; icfVignette = 0.8; icfGrain = 0.12
        case 5: icfSaturation = 0.28; icfContrast = 1.32; icfBrightness = -0.12; icfTemperature = 4800; icfVignette = 1.6; icfGrain = 0.2
        case 100: icfSaturation = 0.86; icfContrast = 1.05; icfTemperature = 6100; icfVignette = 0.6; icfGrain = 0.03
        case 101: icfSaturation = 1.28; icfContrast = 1.06; icfTemperature = 5600; icfVignette = 0.9; icfGrain = 0.16
        case 102:
            icfSaturation = icfOptions.icfColorConfiguration == "cool" ? 0.7 : 0.82
            icfContrast = 0.86; icfBrightness = 0.02
            icfTemperature = icfOptions.icfColorConfiguration == "cool" ? 4800 : 7400
            icfVignette = 1.3; icfGrain = 0.28
        case 103: icfSaturation = 1.04; icfContrast = 0.9; icfTemperature = 5200; icfVignette = 0.85; icfGrain = 0.08
        case 104: icfSaturation = 0.8; icfContrast = 0.95; icfTemperature = 6900; icfVignette = 0.3; icfGrain = 0.02
        default: break
        }

        if icfOptions.icfColorConfiguration == "warm" {
            icfTemperature += 900
            icfSaturation += 0.08
        } else if icfOptions.icfColorConfiguration == "cool" {
            icfTemperature -= 900
        } else if icfOptions.icfColorConfiguration == "faded" {
            icfContrast -= 0.15
            icfSaturation -= 0.22
        }

        if let icfControls = CIFilter(name: "CIColorControls") {
            icfControls.setValue(icfCurrent, forKey: kCIInputImageKey)
            icfControls.setValue(icfSaturation, forKey: kCIInputSaturationKey)
            icfControls.setValue(icfContrast, forKey: kCIInputContrastKey)
            icfControls.setValue(icfBrightness, forKey: kCIInputBrightnessKey)
            if let icfOutput = icfControls.outputImage { icfCurrent = icfOutput }
        }

        if let icfTemp = CIFilter(name: "CITemperatureAndTint") {
            icfTemp.setValue(icfCurrent, forKey: kCIInputImageKey)
            icfTemp.setValue(CIVector(x: CGFloat(icfTemperature), y: 0), forKey: "inputNeutral")
            icfTemp.setValue(CIVector(x: 6500, y: 0), forKey: "inputTargetNeutral")
            if let icfOutput = icfTemp.outputImage { icfCurrent = icfOutput }
        }

        if icfID == 101 {
            if let icfChrome = CIFilter(name: "CIColorCrossPolynomial") {
                icfChrome.setValue(icfCurrent, forKey: kCIInputImageKey)
                icfChrome.setValue(CIVector(x: 1.03, y: 0.02, z: 0.01), forKey: "inputRedCoefficients")
                icfChrome.setValue(CIVector(x: 0.0, y: 1.0, z: 0.02), forKey: "inputGreenCoefficients")
                icfChrome.setValue(CIVector(x: 0.03, y: 0.0, z: 1.04), forKey: "inputBlueCoefficients")
                if let icfOutput = icfChrome.outputImage { icfCurrent = icfOutput }
            }
        }

        if icfID == 5 {
            if let icfMono = CIFilter(name: "CIPhotoEffectNoir") {
                icfMono.setValue(icfCurrent, forKey: kCIInputImageKey)
                if let icfOutput = icfMono.outputImage {
                    icfCurrent = icfOutput
                }
            }
        }
        if icfID == 102 {
            if let icfTransfer = CIFilter(name: "CIColorControls") {
                icfTransfer.setValue(icfCurrent, forKey: kCIInputImageKey)
                icfTransfer.setValue(0.9, forKey: kCIInputSaturationKey)
                if let icfOutput = icfTransfer.outputImage { icfCurrent = icfOutput }
            }
        }

        if let icfVignetteFilter = CIFilter(name: "CIVignette") {
            icfVignetteFilter.setValue(icfCurrent, forKey: kCIInputImageKey)
            icfVignetteFilter.setValue(icfVignette, forKey: kCIInputIntensityKey)
            icfVignetteFilter.setValue(1.4, forKey: kCIInputRadiusKey)
            if let icfOutput = icfVignetteFilter.outputImage { icfCurrent = icfOutput }
        }

        if icfGrain > 0.01, let icfNoise = CIFilter(name: "CIRandomGenerator")?.outputImage {
            let icfCropped = icfNoise.cropped(to: icfInput.extent)
            if let icfMono = CIFilter(name: "CIColorMatrix") {
                icfMono.setValue(icfCropped, forKey: kCIInputImageKey)
                icfMono.setValue(CIVector(x: 0.11, y: 0.11, z: 0.11, w: 0), forKey: "inputRVector")
                icfMono.setValue(CIVector(x: 0.11, y: 0.11, z: 0.11, w: 0), forKey: "inputGVector")
                icfMono.setValue(CIVector(x: 0.11, y: 0.11, z: 0.11, w: 0), forKey: "inputBVector")
                icfMono.setValue(CIVector(x: 0, y: 0, z: 0, w: CGFloat(icfGrain)), forKey: "inputAVector")
                if let icfGrainImage = icfMono.outputImage,
                   let icfBlend = CIFilter(name: "CISoftLightBlendMode") {
                    icfBlend.setValue(icfGrainImage, forKey: kCIInputImageKey)
                    icfBlend.setValue(icfCurrent, forKey: kCIInputBackgroundImageKey)
                    if let icfOutput = icfBlend.outputImage { icfCurrent = icfOutput }
                }
            }
        }

        guard let icfCG = icfContext.createCGImage(icfCurrent, from: icfInput.extent) else { return icfImage }
        return UIImage(cgImage: icfCG, scale: 1, orientation: .up)
    }

    private static func icfApplyPaperBorder(
        _ icfPhoto: UIImage,
        icfBorderIndex: Int,
        icfBackground: String,
        icfCamera: ICFCameraPreset,
        icfIsVideo: Bool
    ) -> UIImage {
        let icfCanvasSize = CGSize(width: 1080, height: 1371)
        let icfWindow = CGRect(x: 158.5, y: 166.0, width: 763.0, height: 797.0)
        let icfFrameColors: [UInt32] = [0xFFFFFF, 0xF2E8D5, 0x161616, 0xFFFFFF, 0xFFFFFF, 0xFFFFFF, 0xEEEAE2, 0xFFFFFF, 0xFFFFFF]
        let icfFrameColor = UIColor(icfHex: icfFrameColors[max(0, min(icfFrameColors.count - 1, icfBorderIndex))])
        let icfInsets: [CGFloat] = [34, 46, 28, 60, 30, 52, 40, 18, 78]
        let icfInset = icfInsets[max(0, min(icfInsets.count - 1, icfBorderIndex))]
        let icfWindowRect = icfWindow.insetBy(dx: icfInset, dy: icfInset)

        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = true
        let icfResult = UIGraphicsImageRenderer(size: icfCanvasSize, format: icfFormat).image { icfContext in
            let icfBackgroundColor: UIColor
            switch icfBackground {
            case "black": icfBackgroundColor = .black
            case "light": icfBackgroundColor = UIColor(white: 0.93, alpha: 1)
            default: icfBackgroundColor = .white
            }
            icfBackgroundColor.setFill()
            icfContext.fill(CGRect(origin: .zero, size: icfCanvasSize))

            icfContext.cgContext.saveGState()
            let icfPath = UIBezierPath(rect: icfWindowRect)
            icfPath.addClip()
            let icfAngle: CGFloat = (icfIsVideo ? 2.0 : 8.0) * .pi / 180.0
            icfContext.cgContext.translateBy(x: icfWindowRect.midX, y: icfWindowRect.midY)
            icfContext.cgContext.rotate(by: icfAngle)
            let icfScaled = icfAspectFillRect(icfImage: icfPhoto, icfTarget: CGRect(x: -icfWindowRect.width / 2, y: -icfWindowRect.height / 2, width: icfWindowRect.width, height: icfWindowRect.height))
            icfPhoto.draw(in: icfScaled)
            icfContext.cgContext.restoreGState()

            if icfBorderIndex == 4 {
                icfFrameColor.setFill()
                let icfBand: CGFloat = 70
                for icfIndex in 0..<16 {
                    let icfX = CGFloat(icfIndex) * (icfCanvasSize.width / 15)
                    let icfEllipse = UIBezierPath(ovalIn: CGRect(x: icfX - icfBand / 2, y: -icfBand / 2, width: icfBand, height: icfBand))
                    icfEllipse.fill()
                    let icfBottom = UIBezierPath(ovalIn: CGRect(x: icfX - icfBand / 2, y: icfCanvasSize.height - icfBand / 2, width: icfBand, height: icfBand))
                    icfBottom.fill()
                }
            } else {
                icfFrameColor.setStroke()
                let icfBorderPath = UIBezierPath(rect: icfWindowRect.insetBy(dx: -3, dy: -3))
                icfBorderPath.lineWidth = 6
                UIColor.black.withAlphaComponent(icfBorderIndex == 3 ? 0.06 : 0.16).setStroke()
                icfBorderPath.stroke()
            }

            if icfBorderIndex == 3 {
                let icfRounded = UIBezierPath(roundedRect: icfWindowRect.insetBy(dx: -14, dy: -14), cornerRadius: 28)
                icfRounded.lineWidth = 12
                icfFrameColor.setStroke()
                icfRounded.stroke()
            }
            if icfBorderIndex == 5 {
                let icfText = "instax mini"
                let icfAttributes: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 22, weight: .semibold),
                    .foregroundColor: UIColor(white: 0.35, alpha: 1)
                ]
                let icfTextSize = icfText.size(withAttributes: icfAttributes)
                icfText.draw(at: CGPoint(x: (icfCanvasSize.width - icfTextSize.width) / 2, y: icfCanvasSize.height - 110), withAttributes: icfAttributes)
            }
        }
        return icfResult
    }

    private static func icfAspectFillRect(icfImage: UIImage, icfTarget: CGRect) -> CGRect {
        let icfImageSize = icfImage.size
        guard icfImageSize.width > 0, icfImageSize.height > 0 else { return icfTarget }
        let icfScale = max(icfTarget.width / icfImageSize.width, icfTarget.height / icfImageSize.height)
        let icfSize = CGSize(width: icfImageSize.width * icfScale, height: icfImageSize.height * icfScale)
        return CGRect(
            x: icfTarget.midX - icfSize.width / 2,
            y: icfTarget.midY - icfSize.height / 2,
            width: icfSize.width,
            height: icfSize.height
        )
    }

    private static func icfApplyWatermark(
        _ icfImage: UIImage,
        icfStyle: Int,
        icfFont: String?,
        icfDate: Date,
        icfFormat: Int
    ) -> UIImage {
        guard icfStyle != 0, icfFont != nil else { return icfImage }
        let icfSize = icfImage.size
        guard icfSize.width > 0 else { return icfImage }
        let icfScale = max(icfSize.width, icfSize.height) / 1080.0
        let icfFontSize = max(18, 34 * icfScale)
        let icfFontName: String?
        switch icfFont {
        case "serif": icfFontName = "Georgia-Bold"
        case "rounded": icfFontName = "AvenirNext-DemiBold"
        case "mono": icfFontName = "Courier-Bold"
        case "script": icfFontName = "SnellRoundhand-Bold"
        default: icfFontName = nil
        }
        let icfUIFont = icfFontName.flatMap { UIFont(name: $0, size: icfFontSize) } ?? UIFont.monospacedDigitSystemFont(ofSize: icfFontSize, weight: .semibold)
        let icfDateText = icfDateString(icfDate, icfFormat: icfFormat)
        let icfPadding = max(24, 42 * icfScale)
        let icfAttributes: [NSAttributedString.Key: Any] = [
            .font: icfUIFont,
            .foregroundColor: UIColor.white.withAlphaComponent(0.92)
        ]
        let icfFormatRenderer = UIGraphicsImageRendererFormat()
        icfFormatRenderer.scale = 1
        icfFormatRenderer.opaque = false
        return UIGraphicsImageRenderer(size: icfSize, format: icfFormatRenderer).image { icfContext in
            icfImage.draw(at: .zero)
            switch icfStyle {
            case 1:
                let icfTime = icfClockString(icfDate)
                icfTime.draw(at: CGPoint(x: icfPadding, y: icfSize.height - icfPadding - icfFontSize * 2.5), withAttributes: icfAttributes)
                icfDateText.draw(at: CGPoint(x: icfPadding, y: icfSize.height - icfPadding - icfFontSize * 0.9), withAttributes: icfAttributes)
            case 2:
                let icfISO = "ISO 400"
                let icfFine = "10M FINE"
                icfISO.draw(at: CGPoint(x: icfPadding, y: icfPadding), withAttributes: icfAttributes)
                let icfFineSize = icfFine.size(withAttributes: icfAttributes)
                icfFine.draw(at: CGPoint(x: icfSize.width - icfPadding - icfFineSize.width, y: icfPadding), withAttributes: icfAttributes)
            case 5:
                icfDateText.draw(at: CGPoint(x: icfPadding, y: icfSize.height - icfPadding - icfFontSize), withAttributes: icfAttributes)
                let icfTop = "DCR"
                icfTop.draw(at: CGPoint(x: icfPadding, y: icfPadding), withAttributes: icfAttributes)
                let icfBattery = UIImage(systemName: "battery.75")?.withTintColor(.white, renderingMode: .alwaysOriginal)
                icfBattery?.draw(in: CGRect(x: icfSize.width - icfPadding - 44 * icfScale, y: icfPadding, width: 44 * icfScale, height: 22 * icfScale))
                let icfBottom = icfClockString(icfDate)
                icfBottom.draw(at: CGPoint(x: icfSize.width - icfPadding - icfBottom.size(withAttributes: icfAttributes).width, y: icfSize.height - icfPadding - icfFontSize), withAttributes: icfAttributes)
            default:
                let icfShadow = NSShadow()
                icfShadow.shadowOffset = CGSize(width: 0, height: 2)
                icfShadow.shadowBlurRadius = 6
                icfShadow.shadowColor = UIColor.black.withAlphaComponent(0.55)
                var icfShadowAttributes = icfAttributes
                icfShadowAttributes[.shadow] = icfShadow
                let icfTextSize = icfDateText.size(withAttributes: icfShadowAttributes)
                icfDateText.draw(at: CGPoint(x: icfSize.width - icfPadding - icfTextSize.width, y: icfSize.height - icfPadding - icfTextSize.height), withAttributes: icfShadowAttributes)
            }
        }
    }

    static func icfDateString(_ icfDate: Date, icfFormat: Int) -> String {
        let icfFormatter = DateFormatter()
        icfFormatter.locale = Locale(identifier: "zh_CN")
        switch icfFormat {
        case 1: icfFormatter.dateFormat = "yyyy.MM.dd"
        case 2: icfFormatter.dateFormat = "MM.dd.yyyy"
        case 3: icfFormatter.dateFormat = "dd.MM.yyyy"
        default: icfFormatter.dateFormat = "yyyy.MM.dd HH:mm"
        }
        return icfFormatter.string(from: icfDate)
    }

    private static func icfClockString(_ icfDate: Date) -> String {
        let icfFormatter = DateFormatter()
        icfFormatter.dateFormat = "HH:mm"
        return icfFormatter.string(from: icfDate)
    }
}
