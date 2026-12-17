// Architecture: MVIStateMachine
// Layer: Data
import Foundation

struct ICFDiskEnvelope: Codable, Sendable {
    let icfSchemaVersion: Int
    let icfSnapshot: ICFSnapshot

    private enum CodingKeys: String, CodingKey {
        case icfSchemaVersion = "schemaVersion"
        case icfSnapshot = "snapshot"
    }
}

actor ICFFileStorage: ICFRepository {
    private let icfUrl: URL
    private var icfCached: ICFSnapshot?

    init(icfUrl: URL) {
        self.icfUrl = icfUrl
    }

    func icfLoad() throws -> ICFSnapshot {
        if let icfCached { return icfCached }
        guard FileManager.default.fileExists(atPath: icfUrl.path) else {
            let icfEmpty = ICFSnapshot.icfEmpty
            icfCached = icfEmpty
            return icfEmpty
        }
        let icfData = try Data(contentsOf: icfUrl)
        let icfEnvelope = try JSONDecoder().decode(ICFDiskEnvelope.self, from: icfData)
        guard icfEnvelope.icfSchemaVersion == 1 else { throw ICFAppError.icfCorruptData }
        try ICFEditRules.icfValidate(icfEnvelope.icfSnapshot)
        icfCached = icfEnvelope.icfSnapshot
        return icfEnvelope.icfSnapshot
    }

    func icfCommit(_ icfCandidate: ICFSnapshot, icfExpected icfRevision: Int) throws -> ICFSnapshot {
        let icfSaved = try icfLoad()
        guard icfSaved.icfRevision == icfRevision, icfCandidate.icfRevision == icfRevision,
              icfRevision < Int.max else { throw ICFAppError.icfConflict }
        try ICFEditRules.icfValidate(icfCandidate)
        var icfNext = icfCandidate
        icfNext.icfRevision += 1
        let icfPayload = try JSONEncoder().encode(ICFDiskEnvelope(icfSchemaVersion: 1, icfSnapshot: icfNext))
        try FileManager.default.createDirectory(
            at: icfUrl.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        try icfPayload.write(to: icfUrl, options: .atomic)
        icfCached = icfNext
        return icfNext
    }

    static func icfDefaultUrl() throws -> URL {
        let icfSupport = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask,
            appropriateFor: nil, create: true
        )
        let icfIdentity = Bundle.main.bundleIdentifier ?? "ImageChensongFovba"
        let icfFolder = icfSupport.appendingPathComponent(icfIdentity, isDirectory: true)
        return icfFolder.appendingPathComponent("plan-k-records.json")
    }
}
