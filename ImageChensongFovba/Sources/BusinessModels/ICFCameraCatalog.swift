// Architecture: MVIStateMachine
// Layer: Domain
import Foundation

enum ICFCameraKind: Int, Codable, Sendable {
    case icfClassic = 1
    case icfVirtual = 2
}

struct ICFCameraCapability: Sendable {
    var icfDisableFocus = false
    var icfDisableExposure = false
    var icfDisableZoom = false
    var icfDisableWhiteBalance = false
    var icfDisableTone = false
    var icfDisableImport = false
    var icfDisableDefaultZoom = false
    var icfSupportsManualExposure = false
}

struct ICFCameraOption: Identifiable, Hashable, Sendable {
    let id: String
    let icfLabel: String
    let icfValue: String
    let icfSymbol: String
}

struct ICFCameraSegment: Identifiable, Hashable, Sendable {
    let id: String
    let icfKind: Int
    let icfTitle: String
    let icfOptions: [ICFCameraOption]
    let icfIsMulti: Bool
}

struct ICFCameraPreset: Identifiable, Hashable, Sendable {
    let id: Int
    let icfName: String
    let icfKind: ICFCameraKind
    let icfRatio: CGFloat
    let icfFixedExposure: Float
    let icfWatermarkStyle: Int
    let icfIsFree: Bool
    let icfCapability: ICFCameraCapability
    let icfSegments: [ICFCameraSegment]
    let icfSymbol: String
    let icfColors: [UInt32]
    let icfIsImportWorkflow: Bool

    static func == (icfLhs: ICFCameraPreset, icfRhs: ICFCameraPreset) -> Bool { icfLhs.id == icfRhs.id }
    func hash(into icfHasher: inout Hasher) { icfHasher.combine(id) }
}

enum ICFCameraCatalog {
    static var icfAll: [ICFCameraPreset] { icfCameras }

    static var icfPhotoCameras: [ICFCameraPreset] { icfCameras.filter { $0.icfKind == .icfClassic } }
    static var icfVideoCameras: [ICFCameraPreset] { icfCameras.filter { $0.icfKind == .icfVirtual } }

    static func icfCamera(_ icfID: Int) -> ICFCameraPreset {
        icfCameras.first(where: { $0.id == icfID }) ?? icfCameras[0]
    }

    private static func icfWatermarkSegment() -> ICFCameraSegment {
        ICFCameraSegment(
            id: "watermark",
            icfKind: 6,
            icfTitle: "日期水印",
            icfOptions: [
                ICFCameraOption(id: "off", icfLabel: "关闭", icfValue: "off", icfSymbol: "textformat"),
                ICFCameraOption(id: "serif", icfLabel: "衬线", icfValue: "serif", icfSymbol: "textformat.abc"),
                ICFCameraOption(id: "rounded", icfLabel: "圆体", icfValue: "rounded", icfSymbol: "textformat.size"),
                ICFCameraOption(id: "mono", icfLabel: "打字机", icfValue: "mono", icfSymbol: "character.cursor.ibeam"),
                ICFCameraOption(id: "script", icfLabel: "手写", icfValue: "script", icfSymbol: "signature")
            ],
            icfIsMulti: false
        )
    }

    private static func icfRatioSegment(_ icfValues: [(String, String)]) -> ICFCameraSegment {
        ICFCameraSegment(
            id: "ratio",
            icfKind: 2,
            icfTitle: "画幅比例",
            icfOptions: icfValues.map { ICFCameraOption(id: $0.0, icfLabel: $0.1, icfValue: $0.0, icfSymbol: "aspectratio") },
            icfIsMulti: false
        )
    }

    private static let icfCameras: [ICFCameraPreset] = [
        ICFCameraPreset(
            id: 1, icfName: "Original", icfKind: .icfClassic, icfRatio: 0.75, icfFixedExposure: 0,
            icfWatermarkStyle: 3, icfIsFree: true,
            icfCapability: ICFCameraCapability(icfDisableImport: true, icfSupportsManualExposure: true),
            icfSegments: [
                icfRatioSegment([("1.0", "1:1"), ("0.75", "4:3"), ("0.5625", "16:9")]),
                icfWatermarkSegment()
            ],
            icfSymbol: "camera.aperture", icfColors: [0xBFA58A, 0x4A4038], icfIsImportWorkflow: false
        ),
        ICFCameraPreset(
            id: 2, icfName: "D Classic", icfKind: .icfClassic, icfRatio: 0.75, icfFixedExposure: 0,
            icfWatermarkStyle: 3, icfIsFree: true,
            icfCapability: ICFCameraCapability(),
            icfSegments: [
                icfRatioSegment([("1.0", "1:1"), ("0.75", "4:3"), ("0.5625", "16:9")]),
                icfWatermarkSegment()
            ],
            icfSymbol: "camera.metering.center.weighted", icfColors: [0x8D9B92, 0x2F3A36], icfIsImportWorkflow: false
        ),
        ICFCameraPreset(
            id: 3, icfName: "Instax Mini", icfKind: .icfClassic, icfRatio: 1.0, icfFixedExposure: 0,
            icfWatermarkStyle: 0, icfIsFree: true,
            icfCapability: ICFCameraCapability(),
            icfSegments: [
                ICFCameraSegment(
                    id: "border", icfKind: 3, icfTitle: "相纸边框",
                    icfOptions: (0..<9).map { icfIndex in
                        ICFCameraOption(
                            id: "border\(icfIndex)",
                            icfLabel: ["经典白", "奶油", "黑边", "圆角", "邮票", "拍立得", "磨砂", "窄边", "宽边"][icfIndex],
                            icfValue: String(icfIndex),
                            icfSymbol: ["rectangle.portrait", "rectangle.portrait.fill", "rectangle", "app", "seal", "photo", "square.dashed", "rectangle.compress.vertical", "rectangle.expand.vertical"][icfIndex]
                        )
                    },
                    icfIsMulti: false
                ),
                ICFCameraSegment(
                    id: "background", icfKind: 4, icfTitle: "背景色",
                    icfOptions: [
                        ICFCameraOption(id: "light", icfLabel: "浅灰", icfValue: "light", icfSymbol: "circle.fill"),
                        ICFCameraOption(id: "black", icfLabel: "黑色", icfValue: "black", icfSymbol: "circle.fill"),
                        ICFCameraOption(id: "clear", icfLabel: "透明", icfValue: "", icfSymbol: "circle.dashed")
                    ],
                    icfIsMulti: false
                )
            ],
            icfSymbol: "photo.on.rectangle", icfColors: [0xE8D8C3, 0xB7825A], icfIsImportWorkflow: false
        ),
        ICFCameraPreset(
            id: 4, icfName: "K-Max", icfKind: .icfClassic, icfRatio: 0.666, icfFixedExposure: 0,
            icfWatermarkStyle: 3, icfIsFree: false,
            icfCapability: ICFCameraCapability(icfDisableFocus: true, icfDisableExposure: true, icfDisableWhiteBalance: true),
            icfSegments: [
                icfRatioSegment([("1.0", "1:1"), ("0.75", "4:3"), ("0.666", "2:3")]),
                icfWatermarkSegment()
            ],
            icfSymbol: "camera.shutter.button", icfColors: [0x7C6F64, 0x23201D], icfIsImportWorkflow: false
        ),
        ICFCameraPreset(
            id: 5, icfName: "FQS", icfKind: .icfClassic, icfRatio: 0.75, icfFixedExposure: -4.0,
            icfWatermarkStyle: 0, icfIsFree: false,
            icfCapability: ICFCameraCapability(
                icfDisableFocus: true, icfDisableExposure: true, icfDisableZoom: true,
                icfDisableWhiteBalance: true, icfDisableTone: true, icfDisableImport: true,
                icfDisableDefaultZoom: true
            ),
            icfSegments: [],
            icfSymbol: "circle.hexagongrid", icfColors: [0xD8D3CB, 0x6E6B66], icfIsImportWorkflow: false
        ),
        ICFCameraPreset(
            id: 100, icfName: "Original（视频）", icfKind: .icfVirtual, icfRatio: 0.5625, icfFixedExposure: 0,
            icfWatermarkStyle: 3, icfIsFree: true,
            icfCapability: ICFCameraCapability(icfDisableImport: true, icfSupportsManualExposure: true),
            icfSegments: [
                icfRatioSegment([("1.0", "1:1"), ("0.75", "4:3"), ("0.5625", "16:9")]),
                icfWatermarkSegment()
            ],
            icfSymbol: "video", icfColors: [0xB5A99A, 0x45403B], icfIsImportWorkflow: false
        ),
        ICFCameraPreset(
            id: 101, icfName: "VHS", icfKind: .icfVirtual, icfRatio: 0.75, icfFixedExposure: 0,
            icfWatermarkStyle: 1, icfIsFree: true,
            icfCapability: ICFCameraCapability(),
            icfSegments: [
                icfRatioSegment([("1.0", "1:1"), ("0.75", "4:3")]),
                icfWatermarkSegment()
            ],
            icfSymbol: "tv", icfColors: [0xA3B5C4, 0x3B4A59], icfIsImportWorkflow: false
        ),
        ICFCameraPreset(
            id: 102, icfName: "Super 8mm", icfKind: .icfVirtual, icfRatio: 0.75, icfFixedExposure: -3.9,
            icfWatermarkStyle: 0, icfIsFree: false,
            icfCapability: ICFCameraCapability(),
            icfSegments: [
                ICFCameraSegment(
                    id: "color", icfKind: 1, icfTitle: "色彩配置",
                    icfOptions: [
                        ICFCameraOption(id: "none", icfLabel: "原色", icfValue: "", icfSymbol: "circle.lefthalf.filled"),
                        ICFCameraOption(id: "warm", icfLabel: "暖调胶片", icfValue: "warm", icfSymbol: "sun.max.fill"),
                        ICFCameraOption(id: "cool", icfLabel: "冷调胶片", icfValue: "cool", icfSymbol: "snowflake"),
                        ICFCameraOption(id: "faded", icfLabel: "褪色胶片", icfValue: "faded", icfSymbol: "camera.filters")
                    ],
                    icfIsMulti: false
                ),
                icfRatioSegment([("1.0", "1:1"), ("0.75", "4:3")]),
                ICFCameraSegment(
                    id: "framerate", icfKind: 7, icfTitle: "帧率",
                    icfOptions: [
                        ICFCameraOption(id: "18", icfLabel: "18 fps", icfValue: "18", icfSymbol: "speedometer"),
                        ICFCameraOption(id: "24", icfLabel: "24 fps", icfValue: "24", icfSymbol: "speedometer")
                    ],
                    icfIsMulti: false
                )
            ],
            icfSymbol: "film.stack", icfColors: [0xD6A15D, 0x6A4E32], icfIsImportWorkflow: false
        ),
        ICFCameraPreset(
            id: 103, icfName: "DCR", icfKind: .icfVirtual, icfRatio: 0.8, icfFixedExposure: 0,
            icfWatermarkStyle: 5, icfIsFree: false,
            icfCapability: ICFCameraCapability(),
            icfSegments: [
                icfRatioSegment([("0.8", "4:5"), ("0.75", "4:3"), ("0.5625", "16:9")]),
                icfWatermarkSegment()
            ],
            icfSymbol: "video.badge.waveform", icfColors: [0x9BB7A6, 0x344A40], icfIsImportWorkflow: false
        ),
        ICFCameraPreset(
            id: 104, icfName: "Inst SS", icfKind: .icfVirtual, icfRatio: 0.75, icfFixedExposure: 0,
            icfWatermarkStyle: 0, icfIsFree: false,
            icfCapability: ICFCameraCapability(icfDisableFocus: true, icfDisableExposure: true, icfDisableZoom: true, icfDisableWhiteBalance: true),
            icfSegments: [],
            icfSymbol: "wand.and.stars", icfColors: [0xD6C6E8, 0x6B5B8E], icfIsImportWorkflow: true
        )
    ]
}

@MainActor
final class ICFCameraConfigStore: ObservableObject {
    @Published private(set) var icfSelections: [Int: [String: String]]

    private let icfDefaults: UserDefaults
    private static let icfKey = "icf.camera.segment.selections"

    init(icfDefaults: UserDefaults = .standard) {
        self.icfDefaults = icfDefaults
        if let icfData = icfDefaults.data(forKey: Self.icfKey),
           let icfDecoded = try? JSONDecoder().decode([Int: [String: String]].self, from: icfData) {
            icfSelections = icfDecoded
        } else {
            icfSelections = [:]
        }
    }

    func icfSelection(icfCameraID: Int, icfSegment: ICFCameraSegment) -> String? {
        if let icfStored = icfSelections[icfCameraID]?[icfSegment.id] { return icfStored }
        return icfSegment.icfOptions.first?.icfValue
    }

    func icfSelect(icfCameraID: Int, icfSegment: ICFCameraSegment, icfValue: String) {
        var icfNext = icfSelections
        var icfCamera = icfNext[icfCameraID] ?? [:]
        icfCamera[icfSegment.id] = icfValue
        icfNext[icfCameraID] = icfCamera
        icfSelections = icfNext
        if let icfData = try? JSONEncoder().encode(icfNext) {
            icfDefaults.set(icfData, forKey: Self.icfKey)
        }
    }

    func icfRatio(for icfCamera: ICFCameraPreset) -> CGFloat {
        guard let icfRatioSegment = icfCamera.icfSegments.first(where: { $0.icfKind == 2 }),
              let icfValue = icfSelection(icfCameraID: icfCamera.id, icfSegment: icfRatioSegment),
              let icfRatio = Double(icfValue), icfRatio > 0 else {
            return icfCamera.icfRatio
        }
        return CGFloat(icfRatio)
    }

    func icfColorConfiguration(for icfCamera: ICFCameraPreset) -> String {
        guard let icfSegment = icfCamera.icfSegments.first(where: { $0.icfKind == 1 }) else { return "" }
        return icfSelection(icfCameraID: icfCamera.id, icfSegment: icfSegment) ?? ""
    }

    func icfBorderIndex(for icfCamera: ICFCameraPreset) -> Int {
        guard let icfSegment = icfCamera.icfSegments.first(where: { $0.icfKind == 3 }),
              let icfValue = icfSelection(icfCameraID: icfCamera.id, icfSegment: icfSegment),
              let icfIndex = Int(icfValue) else { return -1 }
        return icfIndex
    }

    func icfBackground(for icfCamera: ICFCameraPreset) -> String {
        guard let icfSegment = icfCamera.icfSegments.first(where: { $0.icfKind == 4 }),
              let icfValue = icfSelection(icfCameraID: icfCamera.id, icfSegment: icfSegment) else { return "light" }
        return icfValue
    }

    func icfWatermarkFont(for icfCamera: ICFCameraPreset) -> String? {
        guard let icfSegment = icfCamera.icfSegments.first(where: { $0.icfKind == 6 }),
              let icfValue = icfSelection(icfCameraID: icfCamera.id, icfSegment: icfSegment),
              icfValue != "off" else { return nil }
        return icfValue
    }
}
