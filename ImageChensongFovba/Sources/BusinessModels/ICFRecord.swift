// Architecture: MVIStateMachine
// Layer: Domain
import Foundation

struct ICFRecord: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    var icfKind: String
    var icfTitle: String
    var icfAttributes: [String: String]
    var icfCreatedAt: Date

    private enum CodingKeys: String, CodingKey {
        case id
        case icfKind = "kind"
        case icfTitle = "title"
        case icfAttributes = "attributes"
        case icfCreatedAt = "createdAt"
    }
}

enum ICFChange: Codable, Equatable, Sendable {
    case icfSave(ICFRecord)
    case icfDelete(UUID)

    private enum CodingKeys: String, CodingKey {
        case icfSave = "save"
        case icfDelete = "delete"
    }
}

struct ICFSnapshot: Codable, Equatable, Sendable {
    var icfRevision: Int
    var icfRecords: [ICFRecord]

    private enum CodingKeys: String, CodingKey {
        case icfRevision = "revision"
        case icfRecords = "records"
    }

    static let icfEmpty = ICFSnapshot(icfRevision: 0, icfRecords: [])
}

enum ICFAppError: Error, LocalizedError, Sendable {
    case icfEmptyTitle
    case icfDuplicateID
    case icfNotFound
    case icfConflict
    case icfCorruptData
    case icfBusy
    case icfNetwork(String)
    case icfService(String)
    case icfPermissionDenied
    case icfPaywallRequired
    case icfInvalidImage
    case icfCancelled

    var errorDescription: String? {
        switch self {
        case .icfEmptyTitle: "请填写名称"
        case .icfDuplicateID: "数据标识重复"
        case .icfNotFound: "记录已不存在"
        case .icfConflict: "数据已更新，请刷新后重试"
        case .icfCorruptData: "无法读取保存的数据"
        case .icfBusy: "操作进行中，请稍后重试"
        case .icfNetwork(let icfMessage): icfMessage.isEmpty ? "网络连接失败，请稍后重试" : icfMessage
        case .icfService(let icfMessage): icfMessage.isEmpty ? "服务开小差了，请稍后重试" : icfMessage
        case .icfPermissionDenied: "权限未开启，请前往设置开启"
        case .icfPaywallRequired: "需要开通会员后使用"
        case .icfInvalidImage: "图片读取失败，请重新选择"
        case .icfCancelled: "操作已取消"
        }
    }
}

enum ICFEditRules {
    static func icfValidate(_ icfSnapshot: ICFSnapshot) throws {
        guard icfSnapshot.icfRevision >= 0 else { throw ICFAppError.icfCorruptData }
        guard Set(icfSnapshot.icfRecords.map(\.id)).count == icfSnapshot.icfRecords.count else {
            throw ICFAppError.icfDuplicateID
        }
        guard icfSnapshot.icfRecords.allSatisfy({
            !$0.icfTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }) else { throw ICFAppError.icfEmptyTitle }
    }

    static func icfApply(_ icfChange: ICFChange, icfTo icfSource: ICFSnapshot) throws -> ICFSnapshot {
        try icfValidate(icfSource)
        var icfNext = icfSource
        switch icfChange {
        case .icfSave(var icfRecord):
            icfRecord.icfTitle = icfRecord.icfTitle.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !icfRecord.icfTitle.isEmpty else { throw ICFAppError.icfEmptyTitle }
            if let icfIndex = icfNext.icfRecords.firstIndex(where: { $0.id == icfRecord.id }) {
                icfNext.icfRecords[icfIndex] = icfRecord
            } else {
                icfNext.icfRecords.append(icfRecord)
            }
        case .icfDelete(let icfId):
            guard icfNext.icfRecords.contains(where: { $0.id == icfId }) else { throw ICFAppError.icfNotFound }
            icfNext.icfRecords.removeAll { $0.id == icfId }
        }
        return icfNext
    }
}

protocol ICFRepository: Sendable {
    func icfLoad() async throws -> ICFSnapshot
    func icfCommit(_ icfCandidate: ICFSnapshot, icfExpected icfRevision: Int) async throws -> ICFSnapshot
}

protocol ICFFeatureAPI: Sendable {
    func icfLoad() async throws -> ICFSnapshot
    func icfChange(_ icfCommand: ICFChange) async throws -> ICFSnapshot
}
