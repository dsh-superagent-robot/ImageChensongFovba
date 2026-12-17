// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI

enum ICFTab: String, CaseIterable, Identifiable {
    case icfHome
    case icfCamera
    case icfMine

    var id: String { rawValue }

    var icfTitle: String {
        switch self {
        case .icfHome: "首页"
        case .icfCamera: "相机"
        case .icfMine: "我的"
        }
    }

    var icfSymbol: String {
        switch self {
        case .icfHome: "house.fill"
        case .icfCamera: "camera.fill"
        case .icfMine: "person.fill"
        }
    }
}

struct ICFRootView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @State private var icfTab: ICFTab = .icfHome
    @State private var icfSecondaryHome = false

    var body: some View {
        ZStack {
            ICFColors.icfInk.ignoresSafeArea()
            if icfSecondaryHome {
                ICFSecondaryHomeView(icfIsSecondary: $icfSecondaryHome, icfOpenTab: { icfNewTab in
                    icfSecondaryHome = false
                    icfTab = icfNewTab
                })
                .transition(.opacity)
            } else {
                VStack(spacing: 0) {
                    Group {
                        switch icfTab {
                        case .icfHome:
                            ICFHomeView(icfSecondary: $icfSecondaryHome, icfOpenTab: { icfTab = $0 })
                        case .icfCamera:
                            ICFCameraView()
                        case .icfMine:
                            ICFMineView(icfOpenTab: { icfTab = $0 })
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if !icfEnv.icfHidesTabBar {
                        ICFTabBar(icfSelected: $icfTab)
                            .transition(.move(edge: .bottom))
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.22), value: icfSecondaryHome)
        .icfToastHost($icfEnv.icfToast)
        .onChange(of: icfTab) { icfNewTab in
            if icfNewTab == .icfMine {
                Task { await icfEnv.icfRefreshUnread() }
            }
        }
    }
}

struct ICFTabBar: View {
    @Binding var icfSelected: ICFTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(ICFTab.allCases) { icfTab in
                Button {
                    icfSelected = icfTab
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: icfTab.icfSymbol)
                            .font(.system(size: 20, weight: .semibold))
                        Text(icfTab.icfTitle)
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundStyle(icfSelected == icfTab ? ICFColors.icfOrange : Color.white.opacity(0.55))
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(icfTab.icfTitle)
                .accessibilityIdentifier("tab.\(icfTab.rawValue)")
            }
        }
        .padding(.horizontal, 12)
        .background(
            ICFColors.icfTabBar
                .ignoresSafeArea(edges: .bottom)
        )
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.white.opacity(0.06))
                .frame(height: 0.5)
        }
    }
}
