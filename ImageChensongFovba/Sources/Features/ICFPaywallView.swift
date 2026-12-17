// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI

struct ICFPaywallView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss

    let icfAllowClose: Bool
    let icfIsOnboarding: Bool
    var icfOnFinish: (() -> Void)? = nil

    @State private var icfSelectedPlanID = ICFConfiguration.icfYearlyProductID
    @State private var icfLegal: ICFLegalKind?
    @State private var icfMessage: String?
    @State private var icfAgreed = false
    @State private var icfShowAgreement = false

    private var icfSelectedPlan: ICFSubscriptionPlan {
        icfEnv.icfMembership.icfPlans.first(where: { $0.id == icfSelectedPlanID }) ?? icfEnv.icfMembership.icfWeeklyPlan
    }

    var body: some View {
        GeometryReader { icfProxy in
            let icfHeight = icfProxy.size.height
            let icfHeroHeight = min(300, max(186, icfHeight * 0.31))
            ZStack(alignment: .top) {
                Color.black.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        icfHero(icfHeight: icfHeroHeight)
                        VStack(spacing: 14) {
                            icfTitleBlock
                            icfBenefits
                            icfPlanCards
                            icfPurchaseArea
                            icfFooter
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, max(12, icfProxy.safeAreaInsets.bottom + 8))
                    }
                }
                .ignoresSafeArea(edges: .top)

                HStack {
                    if icfIsOnboarding {
                        ICFOnboardingDots(icfCurrent: 2)
                            .padding(.leading, 20)
                    }
                    Spacer()
                    Button {
                        icfClose()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Color.black.opacity(0.32))
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("关闭")
                    .disabled(!icfAllowClose)
                    .opacity(icfAllowClose ? 1 : 0.1)
                    .padding(.trailing, 16)
                }
                .padding(.top, max(8, icfProxy.safeAreaInsets.top))
            }
            .task {
                await icfEnv.icfMembership.icfLoadProducts()
                if let icfYearly = icfEnv.icfMembership.icfPlans.first(where: { $0.icfIsRecommended }) {
                    icfSelectedPlanID = icfYearly.id
                }
            }
            .sheet(item: $icfLegal) { icfKind in
                NavigationStack {
                    ICFLegalView(icfKind: icfKind)
                }
            }
            .overlay {
                if icfShowAgreement {
                    ICFPaywallAgreementOverlay(
                        icfOnCancel: { icfShowAgreement = false },
                        icfOnAgree: {
                            icfAgreed = true
                            icfShowAgreement = false
                            Task { await icfPurchase() }
                        },
                        icfOnLegal: { icfShowAgreement = false; icfLegal = $0 }
                    )
                }
            }
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
    }

    private func icfHero(icfHeight: CGFloat) -> some View {
        ZStack {
            LinearGradient(
                colors: [Color(icfHex: 0x533B2B), Color(icfHex: 0x191714), Color.black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            RadialGradient(
                colors: [ICFColors.icfOrange.opacity(0.55), .clear],
                center: .init(x: 0.72, y: 0.3),
                startRadius: 10,
                endRadius: icfHeight * 0.7
            )
            HStack(alignment: .center, spacing: 20) {
                ICFCameraIllustration()
                    .frame(width: icfHeight * 0.9, height: icfHeight * 0.7)
                VStack(alignment: .leading, spacing: 8) {
                    Text("胶片感CCD")
                        .font(.system(size: 30, weight: .bold, design: .serif))
                        .foregroundStyle(.white)
                    Text("把每一次按下快门\n都变成一段旧时光")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.72))
                        .lineSpacing(4)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.top, 34)
            .padding(.bottom, 10)
        }
        .frame(height: icfHeight)
        .clipped()
        .overlay(alignment: .bottom) {
            LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                .frame(height: 80)
        }
    }

    private var icfTitleBlock: some View {
        VStack(spacing: 5) {
            Text("解锁全部胶片相机与创作能力")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            Text("随时取消 · 一次订阅，畅享全部功能")
                .font(.system(size: 12, weight: .regular))
                .foregroundStyle(ICFColors.icfSoft)
        }
    }

    private var icfBenefits: some View {
        HStack(spacing: 6) {
            icfBenefit(icfIcon: "camera.aperture", icfText: "全部胶片相机")
            icfBenefit(icfIcon: "wand.and.stars", icfText: "AI 绘画与漫画")
            icfBenefit(icfIcon: "square.and.arrow.down", icfText: "高清保存作品")
        }
    }

    private func icfBenefit(icfIcon: String, icfText: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icfIcon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(ICFColors.icfOrange)
            Text(icfText)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.84))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private var icfPlanCards: some View {
        HStack(spacing: 10) {
            ForEach(icfEnv.icfMembership.icfPlans) { icfPlan in
                Button {
                    icfSelectedPlanID = icfPlan.id
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(icfPlan.icfTitle)
                                .font(.system(size: 14, weight: .semibold))
                            Spacer()
                            if icfPlan.icfIsRecommended {
                                Text("推荐")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(ICFColors.icfOrange)
                                    .clipShape(Capsule())
                            }
                        }
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(icfPlan.icfPrice)
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(.white)
                            Text(icfPlan.icfPeriod)
                                .font(.system(size: 10))
                                .foregroundStyle(.white.opacity(0.55))
                        }
                        Text(icfPlan.icfSubtitle)
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.62))
                            .lineLimit(2)
                    }
                    .foregroundStyle(.white)
                    .padding(12)
                    .frame(maxWidth: .infinity, minHeight: 88, alignment: .topLeading)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(icfSelectedPlanID == icfPlan.id ? Color.white.opacity(0.15) : Color.white.opacity(0.06))
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(icfSelectedPlanID == icfPlan.id ? ICFColors.icfOrange : Color.white.opacity(0.12), lineWidth: icfSelectedPlanID == icfPlan.id ? 1.6 : 1)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var icfPurchaseArea: some View {
        VStack(spacing: 8) {
            Button {
                if icfAgreed {
                    Task { await icfPurchase() }
                } else {
                    icfShowAgreement = true
                }
            } label: {
                if icfEnv.icfMembership.icfWorking {
                    ProgressView().tint(.black)
                } else {
                    Text("立即订阅 · \(icfSelectedPlan.icfPrice)")
                }
            }
            .buttonStyle(ICFPrimaryButtonStyle(icfBackground: ICFColors.icfOrange, icfForeground: .black, icfHeight: 50))
            .disabled(icfEnv.icfMembership.icfWorking)

            HStack(spacing: 16) {
                Button("恢复购买") {
                    Task { await icfRestore() }
                }
                Button("会员服务协议") { icfLegal = .icfMembership }
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(.white.opacity(0.68))

            if let icfMessage = icfMessage ?? icfEnv.icfMembership.icfMessage {
                Text(icfMessage)
                    .font(.system(size: 11))
                    .foregroundStyle(icfMessage.contains("成功") ? ICFColors.icfOrange : Color.white.opacity(0.7))
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var icfFooter: some View {
        VStack(spacing: 6) {
            Text("订阅将自动续期，可随时在系统设置中取消。购买即表示同意以下条款。")
                .font(.system(size: 9))
                .foregroundStyle(Color.white.opacity(0.45))
                .multilineTextAlignment(.center)
            HStack(spacing: 4) {
                Button("《隐私协议》") { icfLegal = .icfPrivacy }
                Text("和")
                Button("《服务条款》") { icfLegal = .icfTerms }
            }
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(ICFColors.icfOrange)
        }
    }

    private func icfClose() {
        guard icfAllowClose else { return }
        if let icfOnFinish {
            icfOnFinish()
        } else {
            icfDismiss()
        }
    }

    private func icfPurchase() async {
        let icfSuccess = await icfEnv.icfMembership.icfPurchase(icfPlanID: icfSelectedPlanID)
        if icfSuccess {
            icfEnv.icfShowToast("交易成功")
            if let icfOnFinish {
                icfOnFinish()
            } else {
                icfDismiss()
            }
        } else {
            icfMessage = icfEnv.icfMembership.icfMessage
        }
    }

    private func icfRestore() async {
        let icfSuccess = await icfEnv.icfMembership.icfRestore()
        icfMessage = icfEnv.icfMembership.icfMessage
        if icfSuccess {
            icfEnv.icfShowToast("恢复成功")
            if let icfOnFinish {
                icfOnFinish()
            } else {
                icfDismiss()
            }
        }
    }
}

struct ICFCameraIllustration: View {
    var body: some View {
        GeometryReader { icfProxy in
            let icfWidth = icfProxy.size.width
            let icfHeight = icfProxy.size.height
            ZStack {
                RoundedRectangle(cornerRadius: icfWidth * 0.11, style: .continuous)
                    .fill(
                        LinearGradient(colors: [Color(icfHex: 0xE8D9C2), Color(icfHex: 0xA1764B)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: icfWidth * 0.11, style: .continuous)
                            .stroke(Color.white.opacity(0.4), lineWidth: 1.2)
                    }
                    .shadow(color: .black.opacity(0.5), radius: 18, y: 12)
                Circle()
                    .fill(Color(icfHex: 0x29231D))
                    .frame(width: icfWidth * 0.5)
                    .overlay {
                        Circle()
                            .stroke(Color.white.opacity(0.25), lineWidth: 3)
                            .padding(6)
                        Circle()
                            .fill(
                                RadialGradient(colors: [Color(icfHex: 0x6BA3C9), Color(icfHex: 0x14212B)], center: .init(x: 0.35, y: 0.35), startRadius: 2, endRadius: icfWidth * 0.25)
                            )
                            .padding(14)
                    }
                    .offset(y: icfHeight * 0.02)
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(icfHex: 0x302820))
                    .frame(width: icfWidth * 0.32, height: icfHeight * 0.1)
                    .offset(y: -icfHeight * 0.32)
                Circle()
                    .fill(ICFColors.icfOrange)
                    .frame(width: icfWidth * 0.07)
                    .offset(x: icfWidth * 0.34, y: -icfHeight * 0.3)
                Text("CCD")
                    .font(.system(size: icfWidth * 0.07, weight: .bold, design: .serif))
                    .foregroundStyle(Color.white.opacity(0.75))
                    .offset(x: -icfWidth * 0.26, y: icfHeight * 0.34)
            }
            .frame(width: icfWidth, height: icfHeight)
        }
    }
}


struct ICFPaywallAgreementOverlay: View {
    var icfOnCancel: () -> Void
    var icfOnAgree: () -> Void
    var icfOnLegal: (ICFLegalKind) -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("已阅读并同意")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.black)
                HStack(spacing: 4) {
                    Button("《隐私协议》") { icfOnLegal(.icfPrivacy) }
                    Text("和")
                    Button("《服务条款》") { icfOnLegal(.icfTerms) }
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ICFColors.icfOrange)
                .underline()
                HStack(spacing: 10) {
                    Button("取消") { icfOnCancel() }
                        .buttonStyle(ICFCapsuleButtonStyle(icfBackground: Color(icfHex: 0xF6F5FA), icfForeground: .black))
                    Button("同意") { icfOnAgree() }
                        .buttonStyle(ICFCapsuleButtonStyle(icfBackground: ICFColors.icfOrange, icfForeground: .black))
                }
                .frame(height: 44)
            }
            .padding(20)
            .frame(width: 300)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }
}
