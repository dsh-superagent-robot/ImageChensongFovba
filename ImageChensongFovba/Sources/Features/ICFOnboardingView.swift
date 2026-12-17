// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI

struct ICFPrivacyConsentView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @State private var icfLegal: ICFLegalKind?
    @State private var icfShowPolicyLink = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(icfHex: 0x2A2119), .black], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                Image(uiImage: UIImage(named: "AppIcon") ?? UIImage())
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
                Text("胶片感CCD")
                    .font(.system(size: 24, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                VStack(alignment: .leading, spacing: 12) {
                    Text("隐私协议")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("在你开始使用前，请阅读并同意《隐私协议》和《服务条款》。我们会在你授权后使用相机、相册、麦克风与位置能力，用于拍摄、修图和保存作品。")
                        .font(.system(size: 13))
                        .lineSpacing(5)
                        .foregroundStyle(.white.opacity(0.72))
                    HStack(spacing: 4) {
                        Button("《隐私协议》") { icfLegal = .icfPrivacy }
                        Text("和")
                        Button("《服务条款》") { icfLegal = .icfTerms }
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ICFColors.icfOrange)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 28)
                Spacer()
                Button("同意并继续") {
                    icfEnv.icfAcceptPrivacy()
                }
                .buttonStyle(ICFPrimaryButtonStyle(icfBackground: ICFColors.icfOrange, icfForeground: .black))
                .padding(.horizontal, 28)
                Text("不同意将无法进入应用")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.35))
                    .padding(.bottom, 24)
            }
        }
        .sheet(item: $icfLegal) { icfKind in
            NavigationStack { ICFLegalView(icfKind: icfKind) }
        }
    }
}

struct ICFOnboardingDots: View {
    let icfCurrent: Int

    var body: some View {
        HStack(spacing: 7) {
            ForEach(0..<3, id: \.self) { icfIndex in
                Capsule()
                    .fill(icfIndex == icfCurrent ? ICFColors.icfOrange : Color.white.opacity(0.28))
                    .frame(width: icfIndex == icfCurrent ? 20 : 6, height: 6)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: icfCurrent)
    }
}

struct ICFOnboardingView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @State private var icfPage = 0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            TabView(selection: $icfPage) {
                ICFOnboardingFeaturePage(
                    icfPage: 0,
                    icfTitle: "把日常拍成电影",
                    icfSubtitle: "10 台胶片相机、颗粒与相纸边框\n抬手就是一张有年份的照片",
                    icfIllustration: { ICFOnboardingCameraArt() }
                )
                .tag(0)
                ICFOnboardingFeaturePage(
                    icfPage: 1,
                    icfTitle: "一键修出氛围感",
                    icfSubtitle: "美颜、调色、虚化与拼图\n原图与成片，只差一次点击",
                    icfIllustration: { ICFOnboardingEditorArt() }
                )
                .tag(1)
                ICFPaywallView(
                    icfAllowClose: true,
                    icfIsOnboarding: true,
                    icfOnFinish: { icfEnv.icfCompleteOnboarding() }
                )
                .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea()

            if icfPage < 2 {
                VStack {
                    Spacer()
                    VStack(spacing: 14) {
                        ICFOnboardingDots(icfCurrent: icfPage)
                        Button("继续") {
                            withAnimation(.easeInOut(duration: 0.25)) { icfPage = min(2, icfPage + 1) }
                        }
                        .buttonStyle(ICFPrimaryButtonStyle(icfBackground: ICFColors.icfOrange, icfForeground: .black))
                        .padding(.horizontal, 28)
                    }
                    .padding(.bottom, 12)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct ICFOnboardingFeaturePage<Illustration: View>: View {
    let icfPage: Int
    let icfTitle: String
    let icfSubtitle: String
    @ViewBuilder let icfIllustration: () -> Illustration

    var body: some View {
        GeometryReader { icfProxy in
            VStack(spacing: 0) {
                Spacer(minLength: icfProxy.size.height * 0.09)
                icfIllustration()
                    .frame(height: icfProxy.size.height * 0.5)
                    .padding(.horizontal, 24)
                VStack(spacing: 10) {
                    Text(icfTitle)
                        .font(.system(size: 28, weight: .bold, design: .serif))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                    Text(icfSubtitle)
                        .font(.system(size: 14))
                        .lineSpacing(6)
                        .foregroundStyle(.white.opacity(0.62))
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 26)
                Spacer(minLength: 130)
            }
            .frame(width: icfProxy.size.width, height: icfProxy.size.height)
        }
    }
}

struct ICFOnboardingCameraArt: View {
    var body: some View {
        GeometryReader { icfProxy in
            let icfWidth = icfProxy.size.width
            let icfHeight = icfProxy.size.height
            ZStack {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(
                        LinearGradient(colors: [Color(icfHex: 0xC9A57C), Color(icfHex: 0x54443A), Color(icfHex: 0x191714)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                Image(systemName: "camera.aperture")
                    .font(.system(size: icfWidth * 0.34, weight: .ultraLight))
                    .foregroundStyle(.white.opacity(0.72))
                VStack {
                    Spacer()
                    HStack {
                        Text("F 2.8")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.6))
                        Spacer()
                        Text("400 ISO")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
                .padding(18)
                ForEach(0..<3, id: \.self) { icfIndex in
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.white.opacity(0.14))
                        .frame(width: icfWidth * 0.22, height: icfHeight * 0.34)
                        .rotationEffect(.degrees(Double(icfIndex - 1) * 9))
                        .offset(x: CGFloat(icfIndex - 1) * icfWidth * 0.3, y: icfHeight * 0.16)
                        .overlay {
                            Image(systemName: ["sun.max", "leaf", "cloud.sun"][icfIndex])
                                .font(.system(size: 18, weight: .light))
                                .foregroundStyle(.white.opacity(0.55))
                                .offset(x: CGFloat(icfIndex - 1) * icfWidth * 0.3, y: icfHeight * 0.16)
                        }
                }
                HStack(spacing: 2) {
                    ForEach(0..<6, id: \.self) { icfIndex in
                        Rectangle()
                            .fill(Color.white.opacity(0.3))
                            .frame(width: icfIndex % 3 == 0 ? 12 : 6, height: 1)
                    }
                }
                .offset(y: -icfHeight * 0.36)
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.25), lineWidth: 1)
                    .frame(width: icfWidth * 0.9, height: icfHeight * 0.82)
            }
            .frame(width: icfWidth, height: icfHeight)
            .shadow(color: .black.opacity(0.55), radius: 24, y: 16)
        }
    }
}

struct ICFOnboardingEditorArt: View {
    var body: some View {
        GeometryReader { icfProxy in
            let icfWidth = icfProxy.size.width
            let icfHeight = icfProxy.size.height
            ZStack {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(Color(icfHex: 0x22201C))
                HStack(spacing: 8) {
                    ZStack(alignment: .bottomLeading) {
                        LinearGradient(colors: [Color(icfHex: 0xB9C3B4), Color(icfHex: 0x6A7468)], startPoint: .top, endPoint: .bottom)
                        Text("原图")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(6)
                            .background(Color.black.opacity(0.4))
                            .clipShape(Capsule())
                            .padding(8)
                    }
                    .frame(width: icfWidth * 0.4, height: icfHeight * 0.7)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    ZStack(alignment: .bottomLeading) {
                        LinearGradient(colors: [Color(icfHex: 0xD3A87A), Color(icfHex: 0x3F4A56)], startPoint: .top, endPoint: .bottom)
                        Image(systemName: "sparkles")
                            .font(.system(size: 28))
                            .foregroundStyle(.white.opacity(0.6))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        Text("胶片")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(ICFColors.icfOrange)
                            .clipShape(Capsule())
                            .padding(8)
                    }
                    .frame(width: icfWidth * 0.4, height: icfHeight * 0.7)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                VStack {
                    Spacer()
                    HStack(spacing: 7) {
                        ForEach(["美颜", "调整", "虚化", "拼图"], id: \.self) { icfText in
                            Text(icfText)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.white.opacity(0.8))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.white.opacity(0.1))
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.bottom, 18)
                }
            }
            .frame(width: icfWidth, height: icfHeight)
            .shadow(color: .black.opacity(0.55), radius: 24, y: 16)
        }
    }
}
