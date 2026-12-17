// Architecture: MVIStateMachine
// Layer: Domain
import Foundation

struct ICFClassicCameraSettings: Codable, Equatable, Sendable {
    var icfDelaySeconds: Int
    var icfTapBurst: Bool
    var icfRatioCode: Int
    var icfAutoSave: Bool
    var icfGrid: Bool
    var icfFrontMirror: Bool
    var icfBeauty: Bool

    static let icfDefault = ICFClassicCameraSettings(
        icfDelaySeconds: 0,
        icfTapBurst: false,
        icfRatioCode: 34,
        icfAutoSave: false,
        icfGrid: false,
        icfFrontMirror: true,
        icfBeauty: true
    )
}

struct ICFVirtualCameraSettings: Codable, Equatable, Sendable {
    var icfSaveLocation: Bool
    var icfHorizon: Bool
    var icfGuides: Bool
    var icfZoomMode: Int
    var icfFrontMirror: Bool
    var icfExportAlbum: Bool
    var icfShutterVibration: Bool
    var icfWatermarkFormat: Int
    var icfBeauty: Bool
    var icfConfirmShot: Bool

    static let icfDefault = ICFVirtualCameraSettings(
        icfSaveLocation: false,
        icfHorizon: false,
        icfGuides: false,
        icfZoomMode: 0,
        icfFrontMirror: true,
        icfExportAlbum: true,
        icfShutterVibration: true,
        icfWatermarkFormat: 0,
        icfBeauty: true,
        icfConfirmShot: false
    )
}

@MainActor
final class ICFSettingsStore: ObservableObject {
    @Published private(set) var icfClassic: ICFClassicCameraSettings
    @Published private(set) var icfVirtual: ICFVirtualCameraSettings
    @Published private(set) var icfSelectedCameraID: Int

    private let icfDefaults: UserDefaults
    private static let icfClassicKey = "icf.classic.camera.settings"
    private static let icfSelectedCameraKey = "icf.selected.camera.id"

    static let icfWatermarkFormatTitles = ["自动", "年月日", "月日年", "日月年"]

    init(icfDefaults: UserDefaults = .standard) {
        self.icfDefaults = icfDefaults

        let icfVirtualDefaults: [String: Any] = [
            "icf.virtual.saveLocation": false,
            "icf.virtual.horizon": false,
            "icf.virtual.guides": false,
            "icf.virtual.zoomMode": 0,
            "icf.virtual.frontMirror": true,
            "icf.virtual.exportAlbum": true,
            "icf.virtual.shutterVibration": true,
            "icf.virtual.watermarkFormat": 0,
            "icf.virtual.beauty": true,
            "icf.virtual.confirmShot": false
        ]
        icfDefaults.register(defaults: icfVirtualDefaults)

        if let icfData = icfDefaults.data(forKey: Self.icfClassicKey),
           let icfDecoded = try? JSONDecoder().decode(ICFClassicCameraSettings.self, from: icfData) {
            icfClassic = icfDecoded
        } else {
            icfClassic = .icfDefault
            if let icfData = try? JSONEncoder().encode(ICFClassicCameraSettings.icfDefault) {
                icfDefaults.set(icfData, forKey: Self.icfClassicKey)
            }
        }

        icfVirtual = ICFVirtualCameraSettings(
            icfSaveLocation: icfDefaults.bool(forKey: "icf.virtual.saveLocation"),
            icfHorizon: icfDefaults.bool(forKey: "icf.virtual.horizon"),
            icfGuides: icfDefaults.bool(forKey: "icf.virtual.guides"),
            icfZoomMode: icfDefaults.integer(forKey: "icf.virtual.zoomMode"),
            icfFrontMirror: icfDefaults.bool(forKey: "icf.virtual.frontMirror"),
            icfExportAlbum: icfDefaults.bool(forKey: "icf.virtual.exportAlbum"),
            icfShutterVibration: icfDefaults.bool(forKey: "icf.virtual.shutterVibration"),
            icfWatermarkFormat: icfDefaults.integer(forKey: "icf.virtual.watermarkFormat"),
            icfBeauty: icfDefaults.bool(forKey: "icf.virtual.beauty"),
            icfConfirmShot: icfDefaults.bool(forKey: "icf.virtual.confirmShot")
        )

        let icfStoredCamera = icfDefaults.integer(forKey: Self.icfSelectedCameraKey)
        icfSelectedCameraID = icfStoredCamera > 0 ? icfStoredCamera : (ICFCameraCatalog.icfAll.first?.id ?? 1)
        if !ICFCameraCatalog.icfAll.contains(where: { $0.id == icfSelectedCameraID }) {
            icfSelectedCameraID = ICFCameraCatalog.icfAll.first?.id ?? 1
        }
    }

    func icfUpdateClassic(_ icfTransform: (inout ICFClassicCameraSettings) -> Void) {
        var icfNext = icfClassic
        icfTransform(&icfNext)
        icfClassic = icfNext
        if let icfData = try? JSONEncoder().encode(icfNext) {
            icfDefaults.set(icfData, forKey: Self.icfClassicKey)
        }
        NotificationCenter.default.post(name: .icfClassicCameraSettingsChanged, object: nil)
    }

    func icfUpdateVirtual(_ icfTransform: (inout ICFVirtualCameraSettings) -> Void) {
        var icfNext = icfVirtual
        icfTransform(&icfNext)
        icfVirtual = icfNext
        icfDefaults.set(icfNext.icfSaveLocation, forKey: "icf.virtual.saveLocation")
        icfDefaults.set(icfNext.icfHorizon, forKey: "icf.virtual.horizon")
        icfDefaults.set(icfNext.icfGuides, forKey: "icf.virtual.guides")
        icfDefaults.set(icfNext.icfZoomMode, forKey: "icf.virtual.zoomMode")
        icfDefaults.set(icfNext.icfFrontMirror, forKey: "icf.virtual.frontMirror")
        icfDefaults.set(icfNext.icfExportAlbum, forKey: "icf.virtual.exportAlbum")
        icfDefaults.set(icfNext.icfShutterVibration, forKey: "icf.virtual.shutterVibration")
        icfDefaults.set(icfNext.icfWatermarkFormat, forKey: "icf.virtual.watermarkFormat")
        icfDefaults.set(icfNext.icfBeauty, forKey: "icf.virtual.beauty")
        icfDefaults.set(icfNext.icfConfirmShot, forKey: "icf.virtual.confirmShot")
        NotificationCenter.default.post(name: .icfVirtualCameraSettingsChanged, object: nil)
    }

    func icfSelectCamera(_ icfID: Int) {
        guard ICFCameraCatalog.icfAll.contains(where: { $0.id == icfID }) else { return }
        icfSelectedCameraID = icfID
        icfDefaults.set(icfID, forKey: Self.icfSelectedCameraKey)
    }

    func icfResetForTesting() {
        icfDefaults.removeObject(forKey: Self.icfClassicKey)
        for icfKey in [
            "icf.virtual.saveLocation", "icf.virtual.horizon", "icf.virtual.guides",
            "icf.virtual.zoomMode", "icf.virtual.frontMirror", "icf.virtual.exportAlbum",
            "icf.virtual.shutterVibration", "icf.virtual.watermarkFormat",
            "icf.virtual.beauty", "icf.virtual.confirmShot", Self.icfSelectedCameraKey
        ] {
            icfDefaults.removeObject(forKey: icfKey)
        }
    }
}

extension Notification.Name {
    static let icfClassicCameraSettingsChanged = Notification.Name("icf.classic.settings.changed")
    static let icfVirtualCameraSettingsChanged = Notification.Name("icf.virtual.settings.changed")
    static let icfCameraSelectionChanged = Notification.Name("icf.camera.selection.changed")
    static let icfDrawingRecordsChanged = Notification.Name("icf.drawing.records.changed")
    static let icfMembershipChanged = Notification.Name("icf.membership.changed")
}
