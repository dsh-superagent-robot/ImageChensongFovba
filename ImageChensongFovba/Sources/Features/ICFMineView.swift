// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI
import UIKit

struct ICFMineView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    var icfOpenTab: (ICFTab) -> Void

    @State private var icfPath = NavigationPath()
    @State private var icfCardLocked = false
    @State private var icfShowShare = false
    @State private var icfShareURL = ICFConfiguration.icfShareURL

    var body: some View {
        NavigationStack(path: $icfPath) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    icfProfileHeader
                    icfFunctionList
                    icfRecommendation
                    Spacer(minLength: 20)
                }
            }
            .background(ICFColors.icfInk.ignoresSafeArea())
            .navigationTitle("我的")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(ICFColors.icfInk, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationDestination(for: ICFMineRoute.self) { icfRoute in
                switch icfRoute {
                case .icfDrawings:
                    ICFAIDrawRecordsPage()
                case .icfFeedback:
                    ICFFeedbackListView()
                case .icfAbout:
                    ICFAboutPage()
                case .icfCameraSettings:
                    ICFCameraSettingsPage()
                }
            }
        }
        .onAppear {
            icfEnv.icfHidesTabBar = false
            Task { await icfEnv.icfRefreshUnread() }
        }
        .onChange(of: icfPath.count) { icfCount in
            icfEnv.icfHidesTabBar = icfCount > 0
        }
        .sheet(isPresented: $icfShowShare) {
            ICFShareSheet(icfItems: [URL(string: icfShareURL) ?? URL(string: "https://apps.apple.com")!])
        }
    }

    private var icfProfileHeader: some View {
        VStack(spacing: 0) {
            Button {
                icfOpenPaywall()
            } label: {
                ZStack(alignment: .bottomTrailing) {
                    LinearGradient(
                        colors: [Color(icfHex: 0x4C3A2A), Color(icfHex: 0x1F1A16), Color(icfHex: 0x120F0D)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    HStack(spacing: 14) {
                        Image(systemName: "camera.aperture")
                            .font(.system(size: 37, weight: .ultraLight))
                            .foregroundStyle(ICFColors.icfOrange)
                            .frame(width: 54, height: 54)
                            .background(Color.white.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        VStack(alignment: .leading, spacing: 5) {
                            Text("")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(height: 4)
                            Text("  \(ICFConfiguration.icfDeviceIdentifier)  ")
                                .font(.system(size: 9))
                                .foregroundStyle(.white.opacity(0.45))
                                .lineLimit(1)
                            Text(icfEnv.icfMembership.icfIsVIP ? "已开通会员，尊享VIP特权" : "开通会员解锁更多权限")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(icfEnv.icfMembership.icfIsVIP ? ICFColors.icfOrange : Color.white.opacity(0.6))
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    if !icfEnv.icfMembership.icfIsVIP {
                        Text("立即开通")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(ICFColors.icfOrangeDeep)
                            .padding(.horizontal, 12)
                            .frame(height: 28)
                            .background(Color(icfHex: 0xE8D4B8))
                            .clipShape(Capsule())
                            .padding(10)
                    }
                }
                .frame(height: 77)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(icfCardLocked)
            .accessibilityIdentifier("mine.memberCard")
            .accessibilityLabel("会员卡")
        }
        .frame(height: 80)
        .background(ICFColors.icfInk)
        .padding(.top, 4)
    }

    private var icfFunctionList: some View {
        VStack(spacing: 0) {
            icfRow(icfSymbol: "paintpalette.fill", icfTitle: "我的绘画", icfSubtitle: "查看 AI 生成的作品", icfBadge: 0, icfRoute: .icfDrawings)
            Button {
                icfShowShare = true
            } label: {
                icfRowContent(icfSymbol: "square.and.arrow.up", icfTitle: "分享应用", icfSubtitle: "把胶片感CCD分享给朋友", icfBadge: 0)
            }
            .buttonStyle(.plain)
            icfRow(icfSymbol: "bubble.left.and.bubble.right.fill", icfTitle: "意见反馈", icfSubtitle: "问题和建议都可以告诉我们", icfBadge: icfEnv.icfUnreadFeedback, icfRoute: .icfFeedback)
            icfRow(icfSymbol: "info.circle.fill", icfTitle: "关于我们", icfSubtitle: "版本与产品信息", icfBadge: 0, icfRoute: .icfAbout)
            Button {
                icfCleanCache()
            } label: {
                icfRowContent(icfSymbol: "trash.fill", icfTitle: "清理缓存", icfSubtitle: "清理图片缓存与临时文件", icfBadge: 0)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    private func icfRow(icfSymbol: String, icfTitle: String, icfSubtitle: String, icfBadge: Int, icfRoute: ICFMineRoute) -> some View {
        NavigationLink(value: icfRoute) {
            icfRowContent(icfSymbol: icfSymbol, icfTitle: icfTitle, icfSubtitle: icfSubtitle, icfBadge: icfBadge)
        }
        .buttonStyle(.plain)
    }

    private func icfRowContent(icfSymbol: String, icfTitle: String, icfSubtitle: String, icfBadge: Int) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icfSymbol)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.white.opacity(0.8))
                .frame(width: 32, height: 32)
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(icfTitle)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white)
                    if icfBadge > 0 {
                        Circle().fill(Color(icfHex: 0xFF312A)).frame(width: 6, height: 6)
                    }
                }
                Text(icfSubtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.38))
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.25))
        }
        .frame(height: 60)
        .contentShape(Rectangle())
    }

    private var icfRecommendation: some View {
        GeometryReader { icfProxy in
            let icfWidth = (icfProxy.size.width - 40 - 20 - 18) / 4
            HStack(spacing: 6) {
                icfRecommendationCell(icfSymbol: "paintpalette.fill", icfTitle: "我的绘画", icfBadge: 0, icfWidth: icfWidth) {
                    icfPath.append(ICFMineRoute.icfDrawings)
                }
                icfRecommendationCell(icfSymbol: "camera.fill", icfTitle: "相机设置", icfBadge: 0, icfWidth: icfWidth) {
                    icfPath.append(ICFMineRoute.icfCameraSettings)
                }
                icfRecommendationCell(icfSymbol: "square.and.arrow.up", icfTitle: "分享应用", icfBadge: 0, icfWidth: icfWidth) {
                    icfShowShare = true
                }
                icfRecommendationCell(icfSymbol: "bubble.left.and.bubble.right", icfTitle: "意见反馈", icfBadge: icfEnv.icfUnreadFeedback, icfWidth: icfWidth) {
                    icfPath.append(ICFMineRoute.icfFeedback)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .background(Color.white.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .shadow(color: Color(icfHex: 0xB5BAC9).opacity(0.4), radius: 3, x: 1, y: 1)
            .padding(.horizontal, 10)
            .padding(.top, 14)
        }
        .frame(height: 100)
    }

    private func icfRecommendationCell(icfSymbol: String, icfTitle: String, icfBadge: Int, icfWidth: CGFloat, icfAction: @escaping () -> Void) -> some View {
        Button(action: icfAction) {
            VStack(spacing: 6) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: icfSymbol)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(.white.opacity(0.8))
                    if icfBadge > 0 {
                        Circle().fill(Color(icfHex: 0xFF312A)).frame(width: 6, height: 6)
                    }
                }
                Text(icfTitle)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1)
            }
            .frame(width: icfWidth, height: 80)
            .background(Color.white.opacity(0.04))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func icfOpenPaywall() {
        guard !icfCardLocked else { return }
        icfCardLocked = true
        icfEnv.icfPresentPaywall()
        Task {
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            icfCardLocked = false
        }
    }

    private func icfCleanCache() {
        URLCache.shared.removeAllCachedResponses()
        let icfTemporary = FileManager.default.temporaryDirectory
        if let icfContents = try? FileManager.default.contentsOfDirectory(at: icfTemporary, includingPropertiesForKeys: nil) {
            for icfURL in icfContents {
                try? FileManager.default.removeItem(at: icfURL)
            }
        }
        icfEnv.icfShowToast("清理完成")
    }
}

enum ICFMineRoute: Hashable {
    case icfDrawings
    case icfFeedback
    case icfAbout
    case icfCameraSettings
}

struct ICFAboutPage: View {
    var body: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(uiImage: UIImage(named: "AppIcon") ?? UIImage())
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 88, height: 88)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            Text("胶片感CCD")
                .font(.system(size: 20, weight: .semibold, design: .serif))
                .foregroundStyle(.white)
            Text("V\(ICFConfiguration.icfVersion)")
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.45))
            Spacer()
            Text("用胶片记录日常")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.3))
                .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ICFColors.icfInk.ignoresSafeArea())
        .navigationTitle("关于我们")
        .navigationBarTitleDisplayMode(.inline)
        .icfNavigationChrome()
    }
}
