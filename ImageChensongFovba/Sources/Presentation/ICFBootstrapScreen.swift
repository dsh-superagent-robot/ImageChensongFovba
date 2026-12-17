// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI

struct ICFBootstrapScreen: View {
    @State private var icfEnvironment: ICFAppEnvironment?
    @State private var icfError: String?

    var body: some View {
        Group {
            if let icfEnvironment {
                ICFIntentWorkspace(icfEnvironment: icfEnvironment)
            } else if let icfError {
                ZStack {
                    ICFColors.icfInk.ignoresSafeArea()
                    VStack(spacing: 12) {
                        Text(verbatim: icfError)
                            .font(.system(size: 14))
                            .foregroundStyle(.white)
                        Text("请重新启动应用")
                            .font(.system(size: 12))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
            } else {
                ZStack {
                    ICFColors.icfInk.ignoresSafeArea()
                    ProgressView().tint(ICFColors.icfOrange)
                }
            }
        }
        .task {
            guard icfEnvironment == nil else { return }
            do {
                let icfUrl = try ICFFileStorage.icfDefaultUrl()
                let icfFeature = try ICFAssembly.icfMake(icfUrl: icfUrl)
                let icfNewEnvironment = ICFAppEnvironment(icfFeature: icfFeature)
                icfEnvironment = icfNewEnvironment
                await icfNewEnvironment.icfMembership.icfRefreshEntitlement()
                await icfNewEnvironment.icfMembership.icfLoadProducts()
            } catch {
                icfError = error.localizedDescription
            }
        }
    }
}
