// Architecture: MVIStateMachine
// Layer: Application
import Foundation

enum ICFPagePhase: Sendable {
    case icfReady
    case icfCommitting
}

struct ICFPageTransition {
    static func icfReduce(_ icfCommand: ICFChange, icfFrom icfState: ICFSnapshot) throws -> ICFSnapshot {
        try ICFEditRules.icfApply(icfCommand, icfTo: icfState)
    }
}

actor ICFFeature: ICFFeatureAPI {
    private let icfRepository: any ICFRepository
    private var icfPhase: ICFPagePhase = .icfReady

    init(icfRepository: any ICFRepository) {
        self.icfRepository = icfRepository
    }

    func icfLoad() async throws -> ICFSnapshot {
        try await icfRepository.icfLoad()
    }

    func icfChange(_ icfCommand: ICFChange) async throws -> ICFSnapshot {
        guard case .icfReady = icfPhase else { throw ICFAppError.icfBusy }
        icfPhase = .icfCommitting
        defer { icfPhase = .icfReady }
        let icfCurrent = try await icfRepository.icfLoad()
        let icfProposed = try ICFPageTransition.icfReduce(icfCommand, icfFrom: icfCurrent)
        return try await icfRepository.icfCommit(icfProposed, icfExpected: icfCurrent.icfRevision)
    }
}

enum ICFAssembly {
    static func icfMake(icfUrl: URL) throws -> any ICFFeatureAPI {
        try icfMake(icfRepository: ICFFileStorage(icfUrl: icfUrl))
    }

    static func icfMake(icfRepository: any ICFRepository) throws -> any ICFFeatureAPI {
        ICFFeature(icfRepository: icfRepository)
    }
}
