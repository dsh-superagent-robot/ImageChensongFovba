// Architecture: MVIStateMachine
// Layer: Data
import Foundation

struct ICFFeedbackMessage: Identifiable, Equatable, Sendable {
    let id: String
    let icfContent: String
    let icfCreatedAt: Date
    let icfSenderType: Int
    let icfIsRead: Bool

    var icfIsUser: Bool { icfSenderType == 1 }

    var icfPlainContent: String {
        var icfText = icfContent
        while let icfStart = icfText.range(of: "<img src=\""),
              let icfEnd = icfText.range(of: "\">", range: icfStart.upperBound..<icfText.endIndex) {
            icfText.removeSubrange(icfStart.lowerBound..<icfEnd.upperBound)
        }
        return icfText.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

struct ICFFeedbackThread: Identifiable, Sendable {
    let id: String
    let icfContent: String
    let icfReply: String
    let icfCreatedAt: Date
    let icfReplyDate: Date?
    let icfImages: [String]
}

struct ICFFeedbackService: Sendable {
    let icfNetwork: ICFNetworkClient
    let icfGuid: String
    let icfBundleID: String
    let icfVersion: String

    init(
        icfNetwork: ICFNetworkClient = ICFNetworkClient(),
        icfGuid: String = ICFConfiguration.icfDeviceIdentifier,
        icfBundleID: String = ICFConfiguration.icfBundleID,
        icfVersion: String = ICFConfiguration.icfVersion
    ) {
        self.icfNetwork = icfNetwork
        self.icfGuid = icfGuid
        self.icfBundleID = icfBundleID
        self.icfVersion = icfVersion
    }

    func icfFetchHistory() async throws -> [ICFFeedbackMessage] {
        var icfAll: [ICFFeedbackMessage] = []
        var icfPage = 1
        var icfTotal = Int.max
        while icfPage <= 20, icfAll.count < icfTotal {
            let icfParsed = try await icfFetchPage(icfPage)
            icfAll.append(contentsOf: icfParsed.icfMessages)
            icfTotal = icfParsed.icfTotal
            if icfParsed.icfMessages.isEmpty { break }
            icfPage += 1
        }
        var icfSeen = Set<String>()
        let icfUnique = icfAll.filter { icfSeen.insert($0.id).inserted }
        return icfUnique.sorted {
            if $0.icfCreatedAt == $1.icfCreatedAt { return $0.id < $1.id }
            return $0.icfCreatedAt < $1.icfCreatedAt
        }
    }

    private func icfFetchPage(_ icfPage: Int) async throws -> (icfMessages: [ICFFeedbackMessage], icfTotal: Int) {
        var icfComponents = URLComponents(string: "\(ICFConfiguration.icfFeedbackBaseURL)/storekit/feedback/chat/list")!
        icfComponents.queryItems = [
            URLQueryItem(name: "guid", value: icfGuid),
            URLQueryItem(name: "bid", value: icfBundleID),
            URLQueryItem(name: "page", value: String(max(1, icfPage))),
            URLQueryItem(name: "pageSize", value: "100")
        ]
        guard let icfUrl = icfComponents.url else { throw ICFAppError.icfNetwork("链接无效") }
        var icfRequest = URLRequest(url: icfUrl)
        icfRequest.httpMethod = "GET"
        icfRequest.setValue("application/json", forHTTPHeaderField: "Accept")
        let (icfData, icfResponse) = try await icfNetwork.icfData(for: icfRequest)
        guard (200...299).contains(icfResponse.statusCode) else {
            throw ICFAppError.icfService("反馈列表加载失败（\(icfResponse.statusCode)）")
        }
        guard let icfRoot = try? JSONSerialization.jsonObject(with: icfData) as? [String: Any],
              let icfCode = ICFNetworkClient.icfStatusCode(from: icfRoot), icfCode == 0,
              let icfPayload = icfRoot["data"] as? [String: Any],
              let icfTotal = (icfPayload["total"] as? NSNumber)?.intValue else {
            throw ICFAppError.icfService("反馈列表加载失败")
        }
        let icfList: [[String: Any]]
        if let icfValues = icfPayload["list"] as? [[String: Any]] {
            icfList = icfValues
        } else if icfPayload["list"] is NSNull {
            icfList = []
        } else {
            throw ICFAppError.icfService("反馈列表格式异常")
        }
        let icfFormatter = ISO8601DateFormatter()
        icfFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let icfFallback = ISO8601DateFormatter()
        let icfMessages: [ICFFeedbackMessage] = try icfList.map { icfItem in
            guard let icfId = icfItem["id"] as? NSNumber,
                  let icfContent = icfItem["content"] as? String,
                  let icfCreated = icfItem["createdAt"] as? String,
                  let icfSender = (icfItem["senderType"] as? NSNumber)?.intValue,
                  let icfRead = icfItem["isRead"] as? NSNumber,
                  (icfSender == 1 || icfSender == 2) else {
                throw ICFAppError.icfService("反馈列表格式异常")
            }
            guard let icfDate = icfFormatter.date(from: icfCreated) ?? icfFallback.date(from: icfCreated) else {
                throw ICFAppError.icfService("反馈时间格式异常")
            }
            return ICFFeedbackMessage(
                id: icfId.stringValue,
                icfContent: icfContent,
                icfCreatedAt: icfDate,
                icfSenderType: icfSender,
                icfIsRead: icfRead.intValue != 0
            )
        }
        return (icfMessages, icfTotal)
    }

    func icfUnreadCount() async throws -> Int {
        var icfComponents = URLComponents(string: "\(ICFConfiguration.icfFeedbackBaseURL)/storekit/feedback/chat/unread")!
        icfComponents.queryItems = [
            URLQueryItem(name: "guid", value: icfGuid),
            URLQueryItem(name: "bid", value: icfBundleID)
        ]
        guard let icfUrl = icfComponents.url else { throw ICFAppError.icfNetwork("链接无效") }
        var icfRequest = URLRequest(url: icfUrl)
        icfRequest.httpMethod = "GET"
        icfRequest.setValue("application/json", forHTTPHeaderField: "Accept")
        let (icfData, icfResponse) = try await icfNetwork.icfData(for: icfRequest, icfRetry: 1)
        guard (200...299).contains(icfResponse.statusCode),
              let icfRoot = try? JSONSerialization.jsonObject(with: icfData) as? [String: Any],
              let icfCode = ICFNetworkClient.icfStatusCode(from: icfRoot), icfCode == 0,
              let icfPayload = icfRoot["data"] as? [String: Any],
              let icfUnread = (icfPayload["unreadCount"] as? NSNumber)?.intValue,
              icfUnread >= 0 else {
            throw ICFAppError.icfService("未读数加载失败")
        }
        return icfUnread
    }

    @discardableResult
    func icfSendFeedback(icfContent: String, icfContact: String) async throws -> String {
        let icfTrimmed = icfContent.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !icfTrimmed.isEmpty else { throw ICFAppError.icfService("请填写反馈内容") }
        let icfContactText = icfContact.trimmingCharacters(in: .whitespacesAndNewlines)
        let icfFinal = icfContactText.isEmpty ? icfTrimmed : "\(icfTrimmed)\n联系方式：\(icfContactText)"
        let icfBody: [String: Any] = [
            "guid": icfGuid,
            "bid": icfBundleID,
            "version": icfVersion,
            "content": icfFinal,
            "senderType": 1
        ]
        var icfRequest = URLRequest(url: URL(string: "\(ICFConfiguration.icfFeedbackBaseURL)/storekit/feedback/chat")!)
        icfRequest.httpMethod = "POST"
        icfRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        icfRequest.setValue("application/json", forHTTPHeaderField: "Accept")
        icfRequest.httpBody = try JSONSerialization.data(withJSONObject: icfBody)
        let (icfData, icfResponse) = try await icfNetwork.icfData(for: icfRequest)
        guard (200...299).contains(icfResponse.statusCode),
              let icfRoot = try? JSONSerialization.jsonObject(with: icfData) as? [String: Any],
              let icfCode = ICFNetworkClient.icfStatusCode(from: icfRoot), icfCode == 0,
              let icfPayload = icfRoot["data"] as? [String: Any],
              let icfID = icfPayload["id"] as? NSNumber else {
            throw ICFAppError.icfService("反馈提交失败，请稍后重试")
        }
        return icfID.stringValue
    }

    static func icfThreads(from icfMessages: [ICFFeedbackMessage]) -> [ICFFeedbackThread] {
        var icfThreads: [ICFFeedbackThread] = []
        let icfUsers = icfMessages.filter(\.icfIsUser)
        for (icfIndex, icfUser) in icfUsers.enumerated() {
            let icfNextUserDate = icfIndex + 1 < icfUsers.count ? icfUsers[icfIndex + 1].icfCreatedAt : Date.distantFuture
            let icfReplies = icfMessages.filter {
                !$0.icfIsUser && $0.icfCreatedAt >= icfUser.icfCreatedAt && $0.icfCreatedAt < icfNextUserDate
            }
            let icfReply = icfReplies.map(\.icfPlainContent).filter { !$0.isEmpty }.joined(separator: "\n")
            let icfImages = icfUser.icfContent.icfExtractedImageURLs
            icfThreads.append(
                ICFFeedbackThread(
                    id: icfUser.id,
                    icfContent: icfUser.icfPlainContent,
                    icfReply: icfReply,
                    icfCreatedAt: icfUser.icfCreatedAt,
                    icfReplyDate: icfReplies.last?.icfCreatedAt,
                    icfImages: icfImages
                )
            )
        }
        return icfThreads.sorted { $0.icfCreatedAt > $1.icfCreatedAt }
    }
}

extension String {
    var icfExtractedImageURLs: [String] {
        var icfResults: [String] = []
        var icfRemaining = self
        while let icfStart = icfRemaining.range(of: "<img src=\"") {
            let icfAfter = icfRemaining[icfStart.upperBound...]
            guard let icfEnd = icfAfter.range(of: "\">") else { break }
            icfResults.append(String(icfAfter[..<icfEnd.lowerBound]))
            icfRemaining = String(icfAfter[icfEnd.upperBound...])
        }
        return icfResults
    }
}
