// Architecture: MVIStateMachine
// Layer: Data
@preconcurrency import Photos
import CoreLocation
import Foundation
import UIKit

struct ICFAlbumEntry: Codable, Identifiable, Equatable, Sendable {
    let id: UUID
    let icfFileName: String
    let icfThumbName: String
    let icfKind: String
    let icfCameraID: Int
    let icfCreatedAt: Date
    let icfDuration: Double?

    var icfFileURL: URL? {
        ICFAlbumStore.icfOriginalDirectory?.appendingPathComponent(icfFileName)
    }

    var icfThumbURL: URL? {
        ICFAlbumStore.icfThumbDirectory?.appendingPathComponent(icfThumbName)
    }
}

@MainActor
final class ICFAlbumStore: ObservableObject {
    @Published private(set) var icfEntries: [ICFAlbumEntry] = []

    nonisolated static var icfAlbumDirectory: URL? {
        guard let icfDocuments = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return nil }
        return icfDocuments.appendingPathComponent("本地相册", isDirectory: true)
    }

    nonisolated static var icfOriginalDirectory: URL? {
        icfAlbumDirectory?.appendingPathComponent("原图", isDirectory: true)
    }

    nonisolated static var icfThumbDirectory: URL? {
        icfAlbumDirectory?.appendingPathComponent("缩略图", isDirectory: true)
    }

    private var icfMetadataURL: URL? {
        Self.icfAlbumDirectory?.appendingPathComponent("metadata.json")
    }

    init() {
        icfPrepareDirectories()
        icfLoad()
    }

    private func icfPrepareDirectories() {
        for icfURL in [Self.icfAlbumDirectory, Self.icfOriginalDirectory, Self.icfThumbDirectory].compactMap({ $0 }) {
            try? FileManager.default.createDirectory(at: icfURL, withIntermediateDirectories: true)
        }
    }

    func icfLoad() {
        guard let icfMetadataURL, FileManager.default.fileExists(atPath: icfMetadataURL.path) else {
            icfEntries = []
            return
        }
        do {
            let icfData = try Data(contentsOf: icfMetadataURL)
            let icfDecoded = try JSONDecoder().decode([ICFAlbumEntry].self, from: icfData)
            icfEntries = icfDecoded.sorted { $0.icfCreatedAt > $1.icfCreatedAt }
        } catch {
            // Requirement C-09: corrupt metadata degrades to an empty album instead of crashing.
            icfEntries = []
        }
    }

    func icfAddImage(_ icfImage: UIImage, icfCameraID: Int) throws -> ICFAlbumEntry {
        guard let icfOriginalDirectory = Self.icfOriginalDirectory,
              let icfThumbDirectory = Self.icfThumbDirectory else {
            throw ICFAppError.icfService("本地相册不可用")
        }
        let icfID = UUID()
        let icfName = "\(icfID.uuidString).jpg"
        let icfThumbName = "\(icfID.uuidString)_thumb.jpg"
        guard let icfData = icfImage.jpegData(compressionQuality: 1.0) else {
            throw ICFAppError.icfInvalidImage
        }
        let icfThumb = ICFImageTool.icfThumbnail(icfImage, icfWidth: 300)
        guard let icfThumbData = icfThumb.jpegData(compressionQuality: 0.7) else {
            throw ICFAppError.icfInvalidImage
        }
        try icfData.write(to: icfOriginalDirectory.appendingPathComponent(icfName), options: .atomic)
        try icfThumbData.write(to: icfThumbDirectory.appendingPathComponent(icfThumbName), options: .atomic)
        let icfEntry = ICFAlbumEntry(
            id: icfID,
            icfFileName: icfName,
            icfThumbName: icfThumbName,
            icfKind: "photo",
            icfCameraID: icfCameraID,
            icfCreatedAt: Date(),
            icfDuration: nil
        )
        icfEntries.insert(icfEntry, at: 0)
        icfPersist()
        return icfEntry
    }

    func icfAddVideo(_ icfURL: URL, icfCameraID: Int, icfThumbnail: UIImage?) throws -> ICFAlbumEntry {
        guard let icfOriginalDirectory = Self.icfOriginalDirectory,
              let icfThumbDirectory = Self.icfThumbDirectory else {
            throw ICFAppError.icfService("本地相册不可用")
        }
        let icfID = UUID()
        let icfName = "\(icfID.uuidString).mov"
        let icfThumbName = "\(icfID.uuidString)_thumb.jpg"
        let icfDestination = icfOriginalDirectory.appendingPathComponent(icfName)
        if FileManager.default.fileExists(atPath: icfDestination.path) {
            try FileManager.default.removeItem(at: icfDestination)
        }
        try FileManager.default.copyItem(at: icfURL, to: icfDestination)
        let icfThumb = icfThumbnail ?? ICFSimulatedScene.icfImage(size: CGSize(width: 300, height: 400), icfCameraName: "视频")
        if let icfThumbData = icfThumb.jpegData(compressionQuality: 0.7) {
            try icfThumbData.write(to: icfThumbDirectory.appendingPathComponent(icfThumbName), options: .atomic)
        }
        let icfEntry = ICFAlbumEntry(
            id: icfID,
            icfFileName: icfName,
            icfThumbName: icfThumbName,
            icfKind: "video",
            icfCameraID: icfCameraID,
            icfCreatedAt: Date(),
            icfDuration: nil
        )
        icfEntries.insert(icfEntry, at: 0)
        icfPersist()
        return icfEntry
    }

    func icfDelete(_ icfEntry: ICFAlbumEntry) {
        if let icfFile = icfEntry.icfFileURL { try? FileManager.default.removeItem(at: icfFile) }
        if let icfThumb = icfEntry.icfThumbURL { try? FileManager.default.removeItem(at: icfThumb) }
        icfEntries.removeAll { $0.id == icfEntry.id }
        icfPersist()
    }

    func icfThumbnail(for icfEntry: ICFAlbumEntry) -> UIImage? {
        guard let icfURL = icfEntry.icfThumbURL else { return nil }
        return UIImage(contentsOfFile: icfURL.path)
    }

    var icfLatestThumbnail: UIImage? {
        guard let icfFirst = icfEntries.first else { return nil }
        return icfThumbnail(for: icfFirst)
    }

    var icfPhotoCount: Int { icfEntries.filter { $0.icfKind == "photo" }.count }
    var icfVideoCount: Int { icfEntries.filter { $0.icfKind == "video" }.count }

    private func icfPersist() {
        guard let icfMetadataURL, let icfData = try? JSONEncoder().encode(icfEntries) else { return }
        try? icfData.write(to: icfMetadataURL, options: .atomic)
    }

    static func icfSaveToPhotoLibrary(icfImage: UIImage, icfLocation: CLLocation?) async throws {
        let icfStatus = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard icfStatus == .authorized || icfStatus == .limited else {
            throw ICFAppError.icfPermissionDenied
        }
        try await withCheckedThrowingContinuation { (icfContinuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges {
                let icfRequest = PHAssetChangeRequest.creationRequestForAsset(from: icfImage)
                if let icfLocation {
                    icfRequest.location = icfLocation
                }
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

    static func icfSavePNGToPhotoLibrary(icfData: Data) async throws {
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

    static func icfSaveVideoToPhotoLibrary(icfURL: URL) async throws {
        let icfStatus = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard icfStatus == .authorized || icfStatus == .limited else {
            throw ICFAppError.icfPermissionDenied
        }
        try await withCheckedThrowingContinuation { (icfContinuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: icfURL)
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
