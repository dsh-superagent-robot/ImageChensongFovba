// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI

enum ICFWorkspacePhase: Equatable {
    case icfWaiting
    case icfLoading
    case icfReady(ICFSnapshot)
    case icfWriting(ICFSnapshot)
    case icfLoadFailed(String, icfPrevious: ICFSnapshot?)

    var icfSnapshot: ICFSnapshot? {
        switch self {
        case .icfReady(let icfValue), .icfWriting(let icfValue): icfValue
        case .icfLoadFailed(_, let icfValue?): icfValue
        default: nil
        }
    }

    var icfBusy: Bool {
        switch self {
        case .icfLoading, .icfWriting: true
        default: false
        }
    }
}

struct ICFIntentWorkspace: View {
    @ObservedObject var icfEnvironment: ICFAppEnvironment
    @State private var icfPhase = ICFWorkspacePhase.icfWaiting
    @State private var icfNotice: String?

    private var icfSnapshot: ICFSnapshot? { icfPhase.icfSnapshot }

    var body: some View {
        Group {
            switch icfPhase {
            case .icfWaiting, .icfLoading:
                ZStack {
                    ICFColors.icfInk.ignoresSafeArea()
                    VStack(spacing: 14) {
                        ProgressView().tint(ICFColors.icfOrange)
                        Text("正在读取")
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }
            case .icfLoadFailed(let icfError, icfPrevious: nil):
                ZStack {
                    ICFColors.icfInk.ignoresSafeArea()
                    VStack(spacing: 16) {
                        Text(verbatim: icfError)
                            .font(.system(size: 14))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                        Button("重试") {
                            Task { await icfReload() }
                        }
                        .buttonStyle(ICFPrimaryButtonStyle(icfBackground: ICFColors.icfOrange, icfForeground: .black, icfHeight: 44))
                        .frame(width: 180)
                    }
                }
            default:
                ICFLaunchGateView()
                    .environmentObject(icfEnvironment)
                    .task {
                        if let icfSnapshot {
                            icfEnvironment.icfSnapshot = icfSnapshot
                        }
                    }
            }
        }
        .task { await icfReload() }
        .onChange(of: icfPhase) { icfNewPhase in
            if let icfSnapshot = icfNewPhase.icfSnapshot {
                icfEnvironment.icfSnapshot = icfSnapshot
            }
        }
    }

    private func icfReload() async {
        guard !icfPhase.icfBusy else { return }
        let icfPrevious = icfSnapshot
        icfPhase = .icfLoading
        icfNotice = nil
        do {
            try await icfEnvironment.icfLoad()
            icfPhase = .icfReady(icfEnvironment.icfSnapshot)
        } catch {
            let icfDescription = error.localizedDescription
            icfPhase = .icfLoadFailed(icfDescription, icfPrevious: icfPrevious)
            if icfPrevious != nil {
                icfNotice = icfDescription
            }
        }
    }
}

struct ICFLaunchGateView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment

    var body: some View {
        ZStack {
            if !icfEnv.icfPrivacyAccepted {
                ICFPrivacyConsentView()
                    .transition(.opacity)
            } else if !icfEnv.icfHasCompletedOnboarding {
                ICFOnboardingView()
                    .transition(.opacity)
            } else {
                ICFRootView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: icfEnv.icfPrivacyAccepted)
        .animation(.easeInOut(duration: 0.25), value: icfEnv.icfHasCompletedOnboarding)
        .fullScreenCover(item: $icfEnv.icfPaywall) { icfContext in
            ICFPaywallView(icfAllowClose: icfContext.icfAllowClose, icfIsOnboarding: icfContext.icfIsOnboarding)
                .environmentObject(icfEnv)
        }
        .alert(
            icfEnv.icfPermissions.icfDeniedKind?.icfTitle ?? "",
            isPresented: Binding(
                get: { icfEnv.icfPermissions.icfDeniedKind != nil },
                set: { icfValue in
                    if !icfValue { icfEnv.icfPermissions.icfDeniedKind = nil }
                }
            )
        ) {
            Button("取消", role: .cancel) {
                icfEnv.icfPermissions.icfDeniedKind = nil
            }
            Button("去设置") {
                icfEnv.icfPermissions.icfDeniedKind = nil
                icfEnv.icfPermissions.icfOpenSettings()
            }
        } message: {
            Text(icfEnv.icfPermissions.icfDeniedKind?.icfMessage ?? "")
        }
    }
}
