// Architecture: MVIStateMachine
// Layer: Data
import Foundation
import UIKit

struct ICFDrawStyle: Identifiable, Hashable, Sendable {
    let id: String
    let icfName: String
    let icfPrompt: String
    let icfColors: [UInt32]

    static let icfAll: [ICFDrawStyle] = [
        ICFDrawStyle(id: "retro", icfName: "复古胶片", icfPrompt: "复古胶片摄影风格，细腻颗粒，暖调低饱和，电影感光影", icfColors: [0xC9885F, 0x5D6A82]),
        ICFDrawStyle(id: "anime", icfName: "日系动漫", icfPrompt: "日系动漫风格，干净线条，明亮通透的色彩，细腻背景", icfColors: [0xF3B7C4, 0x6E8DD6]),
        ICFDrawStyle(id: "oil", icfName: "厚涂油画", icfPrompt: "厚涂油画风格，丰富笔触，古典光影，浓郁色彩", icfColors: [0x9E6B3F, 0x2E4057]),
        ICFDrawStyle(id: "water", icfName: "水彩插画", icfPrompt: "水彩插画风格，柔和晕染，清透留白，淡雅配色", icfColors: [0xB8D8D8, 0xE8C8A0]),
        ICFDrawStyle(id: "cyber", icfName: "赛博霓虹", icfPrompt: "赛博朋克霓虹风格，蓝紫光晕，高对比，未来都市", icfColors: [0x6B4EFF, 0x00D4FF])
    ]

    static func icfStyle(for icfID: String?) -> ICFDrawStyle {
        icfAll.first(where: { $0.id == icfID }) ?? icfAll[0]
    }
}

enum ICFDrawSize: String, CaseIterable, Identifiable, Sendable {
    case icfSquare = "1:1"
    case icfPortrait = "3:4"
    case icfWide = "9:16"

    var id: String { rawValue }

    var icfRatio: CGFloat {
        switch self {
        case .icfSquare: 1
        case .icfPortrait: 3.0 / 4.0
        case .icfWide: 9.0 / 16.0
        }
    }

    var icfName: String {
        switch self {
        case .icfSquare: "1:1"
        case .icfPortrait: "3:4"
        case .icfWide: "9:16"
        }
    }
}

struct ICFGenerationService: Sendable {
    let icfNetwork: ICFNetworkClient

    init(icfNetwork: ICFNetworkClient = ICFNetworkClient()) {
        self.icfNetwork = icfNetwork
    }

    func icfGenerate(
        icfImageData: Data,
        icfStyle: ICFDrawStyle,
        icfSize: ICFDrawSize,
        icfFreedom: Int
    ) async throws -> ICFGeneratedPayload {
        let icfPrepared = Self.icfPrepareForUpload(icfImageData)
        guard !icfPrepared.isEmpty else { throw ICFAppError.icfInvalidImage }
        let icfPrompt = icfStyle.icfPrompt
        let icfScale = min(1.0, max(0.0, Double(icfFreedom) / 100.0))
        let icfBodyJSON: [String: Any] = [
            "req_key": "seededit_v3.0",
            "binary_data_base64": [icfPrepared.base64EncodedString()],
            "prompt": icfPrompt,
            "seed": -1,
            "scale": icfScale
        ]
        // The documented image-to-image mode takes no width/height. The selected ratio is
        // applied by trimming the returned image to the chosen output ratio.
        _ = icfSize
        let icfPayload = try await icfSubmit(icfBodyJSON: icfBodyJSON)
        return icfPayload
    }

    func icfGenerateComic(icfImageData: Data) async throws -> ICFGeneratedPayload {
        let icfPrepared = Self.icfPrepareForUpload(icfImageData)
        guard !icfPrepared.isEmpty else { throw ICFAppError.icfInvalidImage }
        let icfBodyJSON: [String: Any] = [
            "req_key": "seededit_v3.0",
            "binary_data_base64": [icfPrepared.base64EncodedString()],
            "prompt": "将照片转换为精致的日系漫画肖像，保留人物五官特征，干净的线稿与柔和赛璐璐上色，浅色背景",
            "seed": -1,
            "scale": 0.7
        ]
        return try await icfSubmit(icfBodyJSON: icfBodyJSON)
    }

    private func icfSubmit(icfBodyJSON: [String: Any]) async throws -> ICFGeneratedPayload {
        let icfRequestBody: [String: Any] = [
            "addr": "https://visual.volcengineapi.com",
            "path": "/",
            "service": "cv",
            "region": "cn-north-1",
            "action": "CVSync2AsyncSubmitTask",
            "version": "2022-08-31",
            "method": "POST",
            "contentType": "application/json",
            "bodyJson": icfBodyJSON
        ]
        var icfRequest = URLRequest(url: ICFConfiguration.icfGenerateURL)
        icfRequest.httpMethod = "POST"
        icfRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        icfRequest.httpBody = try JSONSerialization.data(withJSONObject: icfRequestBody)
        let (icfRaw, icfResponse) = try await icfNetwork.icfData(for: icfRequest)
        guard (200...299).contains(icfResponse.statusCode) else {
            throw ICFAppError.icfService("图片生成失败（\(icfResponse.statusCode)）")
        }
        // The gateway Base64-encodes its JSON response; the raw JSON fallback is tolerated.
        let icfJSONData = Data(base64Encoded: icfRaw) ?? icfRaw
        guard let icfRoot = try? JSONSerialization.jsonObject(with: icfJSONData) as? [String: Any] else {
            throw ICFAppError.icfService("生成服务返回格式异常")
        }
        let icfOuterCode = (icfRoot["code"] as? NSNumber)?.intValue ?? -1
        guard icfOuterCode == 0 else {
            throw ICFAppError.icfService(ICFNetworkClient.icfServerMessage(from: icfRoot) ?? "图片生成失败")
        }
        guard let icfOuterData = icfRoot["data"] as? [String: Any],
              let icfInnerCode = (icfOuterData["code"] as? NSNumber)?.intValue,
              icfInnerCode == 10000,
              let icfInnerData = icfOuterData["data"] as? [String: Any] else {
            throw ICFAppError.icfService(ICFNetworkClient.icfServerMessage(from: icfRoot["data"]) ?? "图片生成失败")
        }
        guard let icfBase64Array = icfInnerData["binary_data_base64"] as? [String],
              let icfFirst = icfBase64Array.first,
              let icfImageData = Data(base64Encoded: icfFirst) else {
            throw ICFAppError.icfService("生成结果为空，请稍后重试")
        }
        let icfRequestID = icfOuterData["request_id"] as? String ?? ""
        return ICFGeneratedPayload(icfImageData: icfImageData, icfRequestID: icfRequestID)
    }

    static func icfPrepareForUpload(_ icfData: Data) -> Data {
        guard let icfImage = UIImage(data: icfData) else { return Data() }
        var icfWorking = icfImage
        if max(icfImage.size.width, icfImage.size.height) > 2048 {
            icfWorking = ICFImageTool.icfResized(icfImage, icfMaxDimension: 2048)
        }
        var icfQuality: CGFloat = 0.85
        var icfOutput = icfWorking.jpegData(compressionQuality: icfQuality) ?? Data()
        while icfOutput.count > 2_400_000, icfQuality > 0.4 {
            icfQuality -= 0.1
            icfOutput = icfWorking.jpegData(compressionQuality: icfQuality) ?? Data()
        }
        if icfOutput.count > 2_400_000 {
            icfWorking = ICFImageTool.icfResized(icfWorking, icfMaxDimension: 1600)
            icfOutput = icfWorking.jpegData(compressionQuality: 0.7) ?? Data()
        }
        return icfOutput
    }
}
