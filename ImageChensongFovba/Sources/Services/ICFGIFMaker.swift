// Architecture: MVIStateMachine
// Layer: Data
import AVFoundation
import Foundation
import ImageIO
@preconcurrency import Photos
import UIKit
import UniformTypeIdentifiers

enum ICFGIFMaker {
    static func icfMakeGIF(icfVideoURL: URL, icfSpeed: Double, icfText: String) async -> Data? {
        let icfAsset = AVURLAsset(url: icfVideoURL)
        let icfGenerator = AVAssetImageGenerator(asset: icfAsset)
        icfGenerator.appliesPreferredTrackTransform = true
        icfGenerator.maximumSize = CGSize(width: 720, height: 1280)
        icfGenerator.requestedTimeToleranceBefore = .zero
        icfGenerator.requestedTimeToleranceAfter = .zero
        let icfDuration = (try? await icfAsset.load(.duration).seconds) ?? 2
        guard icfDuration > 0 else { return nil }
        var icfFrames: [UIImage] = []
        var icfTime = 0.0
        while icfTime < icfDuration {
            let icfCMTime = CMTime(seconds: icfTime, preferredTimescale: 600)
            if let icfCG = try? await icfGenerator.image(at: icfCMTime).image {
                var icfImage = UIImage(cgImage: icfCG)
                if !icfText.isEmpty {
                    icfImage = icfOverlayText(icfImage, icfText: icfText)
                }
                icfFrames.append(icfImage)
            }
            icfTime += 0.25
        }
        guard !icfFrames.isEmpty else { return nil }
        return icfEncodeGIF(icfFrames, icfSpeed: icfSpeed)
    }

    static func icfMakeSimulatedGIF(icfSpeed: Double = 1, icfText: String = "") -> Data? {
        var icfFrames: [UIImage] = []
        for icfIndex in 0..<12 {
            let icfOffset = CGFloat(icfIndex) / 12.0
            let icfSize = CGSize(width: 480, height: 640)
            let icfFormat = UIGraphicsImageRendererFormat()
            icfFormat.scale = 1
            let icfImage = UIGraphicsImageRenderer(size: icfSize, format: icfFormat).image { icfContext in
                let icfGradient = CGGradient(
                    colorsSpace: CGColorSpaceCreateDeviceRGB(),
                    colors: [UIColor(red: 0.93, green: 0.72, blue: 0.5, alpha: 1).cgColor,
                             UIColor(red: 0.25, green: 0.2, blue: 0.17, alpha: 1).cgColor] as CFArray,
                    locations: [0, 1]
                )
                if let icfGradient {
                    icfContext.cgContext.drawLinearGradient(icfGradient, start: .zero, end: CGPoint(x: 0, y: icfSize.height), options: [])
                }
                let icfCircle = CGRect(x: icfSize.width * (0.2 + icfOffset * 0.5), y: icfSize.height * 0.3,
                                       width: icfSize.width * 0.3, height: icfSize.width * 0.3)
                UIColor.white.withAlphaComponent(0.35).setFill()
                icfContext.cgContext.fillEllipse(in: icfCircle)
                let icfText = "表情包"
                let icfAttributes: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 32, weight: .bold),
                    .foregroundColor: UIColor.white.withAlphaComponent(0.8)
                ]
                icfText.draw(at: CGPoint(x: icfSize.width * 0.1, y: icfSize.height * 0.1), withAttributes: icfAttributes)
            }
            icfFrames.append(icfText.isEmpty ? icfImage : icfOverlayText(icfImage, icfText: icfText))
        }
        return icfEncodeGIF(icfFrames, icfSpeed: icfSpeed)
    }

    static func icfEncodeGIF(_ icfFrames: [UIImage], icfSpeed: Double) -> Data? {
        let icfData = NSMutableData()
        guard let icfDestination = CGImageDestinationCreateWithData(icfData as CFMutableData, UTType.gif.identifier as CFString, icfFrames.count, nil) else {
            return nil
        }
        let icfFileProperties: [CFString: Any] = [
            kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]
        ]
        CGImageDestinationSetProperties(icfDestination, icfFileProperties as CFDictionary)
        let icfFrameDelay = 0.25 / max(icfSpeed, 0.1)
        for icfFrame in icfFrames {
            guard let icfCG = icfFrame.cgImage else { continue }
            let icfFrameProperties: [CFString: Any] = [
                kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: icfFrameDelay]
            ]
            CGImageDestinationAddImage(icfDestination, icfCG, icfFrameProperties as CFDictionary)
        }
        guard CGImageDestinationFinalize(icfDestination) else { return nil }
        return icfData as Data
    }

    static func icfOverlayText(_ icfImage: UIImage, icfText: String) -> UIImage {
        let icfSize = icfImage.size
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = true
        return UIGraphicsImageRenderer(size: icfSize, format: icfFormat).image { _ in
            icfImage.draw(at: .zero)
            let icfAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 24, weight: .bold),
                .foregroundColor: UIColor.white
            ]
            let icfTextSize = icfText.size(withAttributes: icfAttributes)
            let icfRect = CGRect(x: (icfSize.width - icfTextSize.width) / 2,
                                 y: icfSize.height - 24 - icfTextSize.height - 12,
                                 width: icfTextSize.width, height: icfTextSize.height)
            NSShadow().apply {
                $0.shadowColor = UIColor.black.withAlphaComponent(0.6)
                $0.shadowBlurRadius = 4
                $0.shadowOffset = CGSize(width: 0, height: 1)
            }
            var icfShadowed = icfAttributes
            let icfShadow = NSShadow()
            icfShadow.shadowColor = UIColor.black.withAlphaComponent(0.6)
            icfShadow.shadowBlurRadius = 4
            icfShadow.shadowOffset = CGSize(width: 0, height: 1)
            icfShadowed[.shadow] = icfShadow
            icfText.draw(in: icfRect, withAttributes: icfShadowed)
        }
    }

    static func icfFirstFrame(_ icfVideoURL: URL) async -> UIImage? {
        let icfAsset = AVURLAsset(url: icfVideoURL)
        let icfGenerator = AVAssetImageGenerator(asset: icfAsset)
        icfGenerator.appliesPreferredTrackTransform = true
        if let icfCG = try? await icfGenerator.image(at: .zero).image {
            return UIImage(cgImage: icfCG)
        }
        return nil
    }
}

private extension NSShadow {
    func apply(_ icfConfigure: (NSShadow) -> Void) {
        icfConfigure(self)
    }
}

extension ICFAlbumStore {
    static func icfSaveGIFToPhotoLibrary(icfData: Data) async throws {
        let icfStatus = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard icfStatus == .authorized || icfStatus == .limited else {
            throw ICFAppError.icfPermissionDenied
        }
        try await withCheckedThrowingContinuation { (icfContinuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges {
                let icfRequest = PHAssetCreationRequest.forAsset()
                icfRequest.addResource(with: .photo, data: icfData, options: nil)
            } completionHandler: { icfSuccess, icfError in
                if let icfError {
                    icfContinuation.resume(throwing: icfError)
                } else if icfSuccess {
                    icfContinuation.resume()
                } else {
                    icfContinuation.resume(throwing: ICFAppError.icfService("保存失败，请稍后重试"))
                }
            }
        }
    }
}
