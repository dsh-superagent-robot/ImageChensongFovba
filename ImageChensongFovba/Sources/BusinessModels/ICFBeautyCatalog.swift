// Architecture: MVIStateMachine
// Layer: Domain
import Foundation

enum ICFBeautyCategory: Int, CaseIterable, Identifiable {
    case icfPreset = 0
    case icfSkin = 1
    case icfFace = 2
    case icfFilter = 3
    case icfSticker = 4

    var id: Int { rawValue }

    var icfTitle: String {
        switch self {
        case .icfPreset: "一键美颜"
        case .icfSkin: "美肤"
        case .icfFace: "美型"
        case .icfFilter: "滤镜"
        case .icfSticker: "贴纸"
        }
    }

    var icfHasSlider: Bool {
        self == .icfSkin || self == .icfFace || self == .icfFilter
    }
}

struct ICFBeautyEffect: Identifiable, Hashable {
    let id: String
    let icfName: String
    let icfDefault: Double
    let icfFilterType: Int
    let icfBidirectional: Bool
    let icfSymbol: String
    let icfColors: [UInt32]
    let icfIsPreset: Bool
    let icfIsSticker: Bool

    init(
        id: String,
        icfName: String,
        icfDefault: Double,
        icfFilterType: Int,
        icfBidirectional: Bool = false,
        icfSymbol: String = "sparkles",
        icfColors: [UInt32] = [0xE8C8B0, 0x8A6A56],
        icfIsPreset: Bool = false,
        icfIsSticker: Bool = false
    ) {
        self.id = id
        self.icfName = icfName
        self.icfDefault = icfDefault
        self.icfFilterType = icfFilterType
        self.icfBidirectional = icfBidirectional
        self.icfSymbol = icfSymbol
        self.icfColors = icfColors
        self.icfIsPreset = icfIsPreset
        self.icfIsSticker = icfIsSticker
    }
}

enum ICFBeautyCatalog {
    static let icfPresets: [ICFBeautyEffect] = [
        ICFBeautyEffect(id: "preset_original", icfName: "原图", icfDefault: 0, icfFilterType: -1, icfSymbol: "circle.slash", icfColors: [0xCCCCCC, 0x777777], icfIsPreset: true),
        ICFBeautyEffect(id: "preset_natural", icfName: "自然", icfDefault: 0.35, icfFilterType: 0, icfSymbol: "leaf", icfColors: [0xDDE6D6, 0x879A7E], icfIsPreset: true),
        ICFBeautyEffect(id: "preset_cute", icfName: "可爱", icfDefault: 0.55, icfFilterType: 1, icfSymbol: "heart", icfColors: [0xF6CDD8, 0xC77A92], icfIsPreset: true),
        ICFBeautyEffect(id: "preset_goddess", icfName: "女神", icfDefault: 0.75, icfFilterType: 2, icfSymbol: "crown", icfColors: [0xE7D3B5, 0xA5764D], icfIsPreset: true),
        ICFBeautyEffect(id: "preset_clear", icfName: "白净", icfDefault: 0.65, icfFilterType: 3, icfSymbol: "sun.max", icfColors: [0xF2F0E9, 0xB7C6CC], icfIsPreset: true)
    ]

    static let icfSkin: [ICFBeautyEffect] = [
        ICFBeautyEffect(id: "skin_whiten", icfName: "美白", icfDefault: 0.6, icfFilterType: 16, icfSymbol: "sun.max.fill"),
        ICFBeautyEffect(id: "skin_rosy", icfName: "红润", icfDefault: 0.6, icfFilterType: 17, icfSymbol: "heart.fill"),
        ICFBeautyEffect(id: "skin_smooth", icfName: "磨皮", icfDefault: 0.7, icfFilterType: 15, icfSymbol: "drop.fill"),
        ICFBeautyEffect(id: "skin_sharpen", icfName: "锐化", icfDefault: 0.2, icfFilterType: 18, icfSymbol: "triangle"),
        ICFBeautyEffect(id: "skin_eyes", icfName: "亮眼", icfDefault: 0.0, icfFilterType: 21, icfSymbol: "eye.fill"),
        ICFBeautyEffect(id: "skin_enhance", icfName: "增强画质", icfDefault: 0.2, icfFilterType: 20, icfSymbol: "wand.and.stars")
    ]

    static let icfFace: [ICFBeautyEffect] = [
        ICFBeautyEffect(id: "face_eye", icfName: "大眼", icfDefault: 0.2, icfFilterType: 0, icfSymbol: "eye"),
        ICFBeautyEffect(id: "face_slim", icfName: "瘦脸", icfDefault: 0.2, icfFilterType: 1, icfSymbol: "face.smiling"),
        ICFBeautyEffect(id: "face_cheek", icfName: "瘦颧骨", icfDefault: 0.2, icfFilterType: 2, icfSymbol: "face.smiling"),
        ICFBeautyEffect(id: "face_chin", icfName: "下巴", icfDefault: 0.5, icfFilterType: 3, icfBidirectional: true, icfSymbol: "face.smiling"),
        ICFBeautyEffect(id: "face_jaw", icfName: "瘦下颔", icfDefault: 0.2, icfFilterType: 4, icfSymbol: "face.smiling"),
        ICFBeautyEffect(id: "face_small", icfName: "小脸", icfDefault: 0.2, icfFilterType: 5, icfSymbol: "face.smiling"),
        ICFBeautyEffect(id: "face_nose", icfName: "瘦鼻", icfDefault: 0.2, icfFilterType: 6, icfSymbol: "nose"),
        ICFBeautyEffect(id: "face_forehead", icfName: "额头", icfDefault: 0.5, icfFilterType: 7, icfBidirectional: true, icfSymbol: "face.smiling"),
        ICFBeautyEffect(id: "face_mouth", icfName: "嘴巴", icfDefault: 0.5, icfFilterType: 8, icfBidirectional: true, icfSymbol: "mouth"),
        ICFBeautyEffect(id: "face_philtrum", icfName: "人中", icfDefault: 0.5, icfFilterType: 9, icfBidirectional: true, icfSymbol: "face.smiling"),
        ICFBeautyEffect(id: "face_longnose", icfName: "长鼻", icfDefault: 0.5, icfFilterType: 10, icfBidirectional: true, icfSymbol: "nose"),
        ICFBeautyEffect(id: "face_eyespan", icfName: "眼距", icfDefault: 0.5, icfFilterType: 11, icfBidirectional: true, icfSymbol: "eye"),
        ICFBeautyEffect(id: "face_smile", icfName: "微笑嘴角", icfDefault: 0.0, icfFilterType: 12, icfSymbol: "mouth"),
        ICFBeautyEffect(id: "face_eyeangle", icfName: "眼睛角度", icfDefault: 0.5, icfFilterType: 13, icfBidirectional: true, icfSymbol: "eye"),
        ICFBeautyEffect(id: "face_corner", icfName: "开眼角", icfDefault: 0.0, icfFilterType: 14, icfSymbol: "eye")
    ]

    static let icfFilters: [ICFBeautyEffect] = {
        let icfNames = ["原图", "城市", "初恋", "初心", "粉嫩", "琥珀", "冷库", "美味", "奶茶", "拍立得", "清新", "日系", "日杂", "唯美"]
        let icfDefaults: [Double] = [0.0, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.8, 0.2, 0.8]
        let icfPalettes: [[UInt32]] = [
            [0xCCCCCC, 0x888888], [0x9FB0C4, 0x3C4A5E], [0xF2C7CE, 0xB06A7A], [0xE7D8C2, 0x9C8468],
            [0xF7C9D8, 0xD98FA8], [0xE3B36F, 0x7A4E2E], [0x9FD3E8, 0x3F6F8F], [0xF5B36A, 0xA2472A],
            [0xD8BFA8, 0x8A6A54], [0xE9DCC4, 0x9E8C74], [0xCBE7DE, 0x6E9C8F], [0xE8E2D6, 0x8E877C],
            [0xD3C6B5, 0x6B6258], [0xF3D7C8, 0xB8776B]
        ]
        return icfNames.enumerated().map { icfIndex, icfName in
            ICFBeautyEffect(
                id: "filter_\(icfIndex)",
                icfName: icfName,
                icfDefault: icfDefaults[icfIndex],
                icfFilterType: 100 + icfIndex,
                icfSymbol: "camera.filters",
                icfColors: icfPalettes[icfIndex]
            )
        }
    }()

    static let icfStickers: [ICFBeautyEffect] = {
        var icfEffects: [ICFBeautyEffect] = [
            ICFBeautyEffect(id: "sticker_original", icfName: "原图", icfDefault: 0, icfFilterType: -1, icfSymbol: "circle.slash", icfColors: [0xCCCCCC, 0x777777], icfIsSticker: true)
        ]
        let icfEmojis = [
            "😀", "😃", "😄", "😁", "😆", "😅", "😂", "🤣", "😊", "😇", "🙂", "🙃", "😉", "😌", "😍", "🥰",
            "😘", "😗", "😙", "😚", "😋", "😛", "😝", "😜", "🤪", "🤨", "🧐", "🤓", "😎", "🥳", "😏", "😒",
            "😞", "😔", "😟", "😕", "🙁", "😣", "😖", "😫", "😩", "🥺", "😢", "😭", "😤", "😠", "😡", "🤯",
            "😳", "🥵", "🥶", "😱", "😨", "😰", "😥", "😓", "🤗", "🤔", "🤭", "🤫", "🤥", "😶", "😐", "😑",
            "😬", "🙄", "😯", "😦", "😧"
        ]
        for (icfIndex, icfEmoji) in icfEmojis.prefix(69).enumerated() {
            icfEffects.append(
                ICFBeautyEffect(
                    id: "sticker_\(icfIndex + 1)",
                    icfName: icfEmoji,
                    icfDefault: 0.6,
                    icfFilterType: 200 + icfIndex,
                    icfSymbol: "face.smiling",
                    icfColors: [0xF3D9C0, 0xB98C6D],
                    icfIsSticker: true
                )
            )
        }
        return icfEffects
    }()

    static let icfSkinEnhance: [ICFBeautyEffect] = [
        ICFBeautyEffect(id: "enhance_skin", icfName: "美肤", icfDefault: 0.6, icfFilterType: 300),
        ICFBeautyEffect(id: "enhance_whiten", icfName: "美白", icfDefault: 0.6, icfFilterType: 301),
        ICFBeautyEffect(id: "enhance_clear", icfName: "清晰", icfDefault: 0.0, icfFilterType: 302),
        ICFBeautyEffect(id: "enhance_eyes", icfName: "亮眼", icfDefault: 0.0, icfFilterType: 303),
        ICFBeautyEffect(id: "enhance_dark", icfName: "黑眼圈", icfDefault: 0.0, icfFilterType: 304),
        ICFBeautyEffect(id: "enhance_nasolabial", icfName: "法令纹", icfDefault: 0.0, icfFilterType: 305)
    ]

    static func icfEffects(for icfCategory: ICFBeautyCategory) -> [ICFBeautyEffect] {
        switch icfCategory {
        case .icfPreset: icfPresets
        case .icfSkin: icfSkin
        case .icfFace: icfFace
        case .icfFilter: icfFilters
        case .icfSticker: icfStickers
        }
    }
}

struct ICFBeautyState: Equatable, Codable {
    var icfCategory: Int = 0
    var icfPresetID: String = "preset_original"
    var icfSkinValues: [String: Double]
    var icfFaceValues: [String: Double]
    var icfFilterID: String = "filter_0"
    var icfFilterStrength: Double = 0
    var icfStickerID: String = "sticker_original"
    var icfActiveEffectID: String?
    var icfIsEnabled: Bool = false

    init() {
        icfSkinValues = Dictionary(uniqueKeysWithValues: ICFBeautyCatalog.icfSkin.map { ($0.id, $0.icfDefault) })
        icfFaceValues = Dictionary(uniqueKeysWithValues: ICFBeautyCatalog.icfFace.map { ($0.id, $0.icfDefault) })
    }

    var icfHasAnyEffect: Bool {
        icfIsEnabled || icfPresetID != "preset_original" || icfFilterID != "filter_0" || icfStickerID != "sticker_original" ||
        icfSkinValues.values.contains(where: { $0 > 0.001 }) || icfFaceValues.values.contains(where: { abs($0) > 0.001 })
    }

    mutating func icfSelect(icfEffect: ICFBeautyEffect, icfCategory: ICFBeautyCategory) {
        icfIsEnabled = true
        switch icfCategory {
        case .icfPreset:
            icfPresetID = icfEffect.id
        case .icfSkin:
            icfActiveEffectID = icfEffect.id
            icfSkinValues[icfEffect.id] = icfEffect.icfDefault
        case .icfFace:
            icfActiveEffectID = icfEffect.id
            icfFaceValues[icfEffect.id] = icfEffect.icfDefault
        case .icfFilter:
            icfFilterID = icfEffect.id
            icfFilterStrength = icfEffect.icfDefault
            icfActiveEffectID = icfEffect.id
        case .icfSticker:
            icfStickerID = icfEffect.id
        }
    }

    mutating func icfSetSlider(_ icfValue: Double) {
        guard let icfActiveEffectID else { return }
        if icfActiveEffectID.hasPrefix("skin_") {
            icfSkinValues[icfActiveEffectID] = icfValue / 100.0
        } else if icfActiveEffectID.hasPrefix("face_") {
            icfFaceValues[icfActiveEffectID] = icfValue / 100.0
        } else if icfActiveEffectID.hasPrefix("filter_") {
            icfFilterStrength = icfValue / 100.0
        }
    }

    func icfSliderValue() -> Double {
        guard let icfActiveEffectID else { return 0 }
        let icfBase: Double
        if icfActiveEffectID.hasPrefix("skin_") {
            icfBase = icfSkinValues[icfActiveEffectID] ?? 0
        } else if icfActiveEffectID.hasPrefix("face_") {
            icfBase = icfFaceValues[icfActiveEffectID] ?? 0
        } else if icfActiveEffectID.hasPrefix("filter_") {
            icfBase = icfFilterStrength
        } else {
            icfBase = 0
        }
        return icfBase * 100.0
    }
}


enum ICFBeautyPersistence {
    private static let icfKey = "icf.beauty.state.v1"

    static func icfLoad() -> ICFBeautyState {
        guard let icfData = UserDefaults.standard.data(forKey: icfKey),
              let icfDecoded = try? JSONDecoder().decode(ICFBeautyState.self, from: icfData) else {
            return ICFBeautyState()
        }
        return icfDecoded
    }

    static func icfSave(_ icfState: ICFBeautyState) {
        guard let icfData = try? JSONEncoder().encode(icfState) else { return }
        UserDefaults.standard.set(icfData, forKey: icfKey)
    }
}
