// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI

struct ICFSecondaryHomeView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Binding var icfIsSecondary: Bool
    var icfOpenTab: (ICFTab) -> Void

    @State private var icfPath = NavigationPath()
    @State private var icfCarouselIndex = 0
    @State private var icfShowEditor = false
    @State private var icfEditorEntry: Int?
    @State private var icfShowSlimming = false
    @State private var icfTimer: Timer?

    var body: some View {
        NavigationStack(path: $icfPath) {
            ZStack(alignment: .top) {
                Color(icfHex: 0xF6F2EA).ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        icfCarousel
                        icfFunctionGrid
                        Spacer(minLength: 30)
                    }
                    .padding(.top, 58)
                }
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("胶片感CCD")
                            .font(.system(size: 20, weight: .bold, design: .serif))
                            .foregroundStyle(Color(icfHex: 0x241C16))
                        Text("记录你的旧时光")
                            .font(.system(size: 10))
                            .foregroundStyle(Color(icfHex: 0x8B7C6D))
                    }
                    Spacer()
                    Button {
                        withAnimation { icfIsSecondary = false }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "rectangle.2.swap")
                            Text("切换样式")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(height: 34)
                        .background(Color(icfHex: 0x241C16))
                        .clipShape(Capsule())
                    }
                    .accessibilityIdentifier("secondary.switchStyle")
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: ICFHomeRoute.self) { icfRoute in
                switch icfRoute {
                case .icfAIPoster: ICFAIDrawPosterPage()
                case .icfComicIntro: ICFComicIntroPage()
                case .icfCollage: ICFCollageCategoryPage()
                case .icfSlimming: ICFSlimmingPage()
                case .icfCameraStore: ICFCameraStorePage()
                case .icfAbout: ICFAboutPage()
                }
            }
        }
        .fullScreenCover(isPresented: $icfShowEditor) {
            ICFEditorEntryView(icfEntryFunction: icfEditorEntry, icfInitialImage: nil)
                .environmentObject(icfEnv)
        }
        .fullScreenCover(isPresented: $icfShowSlimming) {
            ICFSlimmingPage().environmentObject(icfEnv)
        }
        .onAppear {
            icfEnv.icfHidesTabBar = false
            icfStartCarousel()
        }
        .onDisappear {
            icfTimer?.invalidate()
            icfTimer = nil
        }
    }

    private var icfCarousel: some View {
        VStack(spacing: 8) {
            TabView(selection: $icfCarouselIndex) {
                ForEach(0..<5, id: \.self) { icfIndex in
                    Button {
                        if let icfAction = ICFHomeFeed.icfCarouselActions[icfIndex] {
                            icfHandle(icfAction)
                        }
                    } label: {
                        ZStack(alignment: .bottomLeading) {
                            LinearGradient(
                                colors: ICFHomeFeed.icfCarouselColors[icfIndex].map { Color(icfHex: $0) },
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                            VStack(alignment: .leading, spacing: 8) {
                                Text(icfIndex == 0 ? "胶片感CCD" : "创作灵感")
                                    .font(.system(size: 11, weight: .semibold))
                                    .tracking(3)
                                    .foregroundStyle(.white.opacity(0.7))
                                Text(ICFHomeFeed.icfCarouselTitles[icfIndex])
                                    .font(.system(size: 25, weight: .bold, design: .serif))
                                    .foregroundStyle(.white)
                                if icfIndex > 0 {
                                    Text("立即体验")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(.black)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(ICFColors.icfOrange)
                                        .clipShape(Capsule())
                                }
                            }
                            .padding(22)
                            Image(systemName: ["camera.aperture", "square.grid.2x2", "wand.and.stars", "face.smiling", "sparkles"][icfIndex])
                                .font(.system(size: 108, weight: .ultraLight))
                                .foregroundStyle(.white.opacity(0.18))
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                                .padding(16)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 16)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 300)
            HStack(spacing: 6) {
                ForEach(0..<5, id: \.self) { icfIndex in
                    Capsule()
                        .fill(icfIndex == icfCarouselIndex ? ICFColors.icfOrange : Color(icfHex: 0xC2C7CE))
                        .frame(width: icfIndex == icfCarouselIndex ? 18 : 6, height: 5)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: icfCarouselIndex)
        }
    }

    private var icfFunctionGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("开始创作")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color(icfHex: 0x241C16))
                .padding(.horizontal, 16)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 4), spacing: 4) {
                ForEach(ICFHomeFeed.icfSecondaryFunctions, id: \.self) { icfID in
                    if let icfFunction = ICFHomeFeed.icfFunctions[icfID] {
                        Button {
                            icfHandle(icfID)
                        } label: {
                            VStack(spacing: 8) {
                                Image(systemName: icfFunction.icfSymbol)
                                    .font(.system(size: 25, weight: .light))
                                    .foregroundStyle(Color(icfHex: 0x2C241D))
                                Text(icfFunction.icfTitle)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(Color(icfHex: 0x2C241D))
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 92)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 8)
        }
    }

    private func icfStartCarousel() {
        icfTimer?.invalidate()
        icfTimer = Timer.scheduledTimer(withTimeInterval: 4, repeats: true) { _ in
            Task { @MainActor in
                withAnimation(.easeInOut(duration: 0.3)) {
                    icfCarouselIndex = (icfCarouselIndex + 1) % 5
                }
            }
        }
    }

    private func icfHandle(_ icfID: Int) {
        switch icfID {
        case 5:
            icfPath.append(ICFHomeRoute.icfAIPoster)
        case 10:
            icfPath.append(ICFHomeRoute.icfComicIntro)
        case 11:
            icfPath.append(ICFHomeRoute.icfCollage)
        case 1:
            guard icfEnv.icfCheckMembershipGate() else { return }
            Task {
                guard await icfEnv.icfRequirePhotoAccess() else { return }
                icfShowSlimming = true
            }
        case 2, 3, 6, 7:
            guard icfEnv.icfCheckMembershipGate() else { return }
            Task {
                guard await icfEnv.icfRequirePhotoAccess() else { return }
                icfEditorEntry = icfID == 6 ? 4 : icfID
                icfShowEditor = true
            }
        default:
            break
        }
    }
}
