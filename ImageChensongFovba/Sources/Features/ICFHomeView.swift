// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI
import UIKit

enum ICFHomeRoute: Hashable {
    case icfAIPoster
    case icfComicIntro
    case icfCollage
    case icfSlimming
    case icfCameraStore
    case icfAbout
}

struct ICFHomeFunction: Identifiable {
    let id: Int
    let icfTitle: String
    let icfSymbol: String
}

struct ICFHomeFeedItem: Identifiable {
    let id: Int
    let icfTitle: String
    let icfCategory: String
    let icfImage: UIImage
    let icfAction: Int
}

enum ICFHomeFeed {
    static let icfFunctions: [Int: ICFHomeFunction] = [
        1: ICFHomeFunction(id: 1, icfTitle: "瘦身", icfSymbol: "figure.arms.open"),
        2: ICFHomeFunction(id: 2, icfTitle: "背景虚化", icfSymbol: "person.crop.artframe"),
        3: ICFHomeFunction(id: 3, icfTitle: "画质修复", icfSymbol: "wand.and.rays"),
        5: ICFHomeFunction(id: 5, icfTitle: "AI绘画", icfSymbol: "paintbrush.pointed.fill"),
        6: ICFHomeFunction(id: 6, icfTitle: "图片美化", icfSymbol: "photo.on.rectangle.angled"),
        7: ICFHomeFunction(id: 7, icfTitle: "马赛克", icfSymbol: "square.grid.3x3.fill"),
        10: ICFHomeFunction(id: 10, icfTitle: "漫画脸", icfSymbol: "face.smiling.inverse"),
        11: ICFHomeFunction(id: 11, icfTitle: "故事拼图", icfSymbol: "square.grid.2x2")
    ]

    static let icfExpandedFunctions = [2, 7, 1]
    static let icfCollapsedFunctions = [5, 6, 1, 2, 7, 11]
    static let icfSecondaryFunctions = [6, 1, 2, 5, 7, 3, 10, 11]

    static let icfCarouselActions: [Int?] = [nil, 11, 6, 10, 5]

    @MainActor static let icfFeed: [ICFHomeFeedItem] = {
        let icfTitles = ["夏日胶片日记", "旧城散步", "把海风装进相册", "午后咖啡馆", "一场复古婚礼"]
        let icfCategories = ["胶片摄影", "城市漫游", "旅行灵感", "生活碎片", "人像灵感"]
        let icfColors: [[Color]] = [
            [Color(icfHex: 0xD8B48A), Color(icfHex: 0x4A3B32)],
            [Color(icfHex: 0x9DADA5), Color(icfHex: 0x33413C)],
            [Color(icfHex: 0x82A9C4), Color(icfHex: 0x2B3F52)],
            [Color(icfHex: 0xC78D62), Color(icfHex: 0x5B3A2A)],
            [Color(icfHex: 0xD9B5B9), Color(icfHex: 0x6A4148)]
        ]
        return icfTitles.enumerated().map { icfIndex, icfTitle in
            ICFHomeFeedItem(
                id: icfIndex,
                icfTitle: icfTitle,
                icfCategory: icfCategories[icfIndex],
                icfImage: ICFImageTool.icfGradientArtwork(
                    icfTitle: icfTitle,
                    icfColors: icfColors[icfIndex],
                    icfSize: CGSize(width: 480, height: 640)
                ),
                icfAction: icfIndex == 0 ? 5 : icfIndex + 2
            )
        }
    }()

    static let icfCarouselTitles = ["胶片的夏天", "拼出你的故事", "一键修出氛围感", "生成你的漫画脸", "AI 让想象发生"]
    static let icfCarouselColors: [[UInt32]] = [
        [0xC79B72, 0x3E332B], [0x8A6FB0, 0x2B223D], [0xD9A28E, 0x5B3A3A],
        [0x6FA7C9, 0x223746], [0xE0A36A, 0x4B3320]
    ]
}

struct ICFHomeScrollOffsetKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct ICFHomeView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Binding var icfSecondary: Bool
    var icfOpenTab: (ICFTab) -> Void

    @State private var icfPath = NavigationPath()
    @State private var icfProgress: CGFloat = 0
    @State private var icfEditorEntry: Int?
    @State private var icfShowEditor = false
    @State private var icfShowSlimming = false

    private let icfExpandedHeight: CGFloat = 286
    private let icfCollapsedHeight: CGFloat = 80

    var body: some View {
        NavigationStack(path: $icfPath) {
            GeometryReader { icfProxy in
                let icfTopInset = icfProxy.safeAreaInsets.top
                ZStack(alignment: .top) {
                    ICFColors.icfTabBar.ignoresSafeArea()
                    ScrollViewReader { icfScrollProxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 0) {
                            Color.clear.frame(height: icfExpandedHeight + icfTopInset).id("icf.home.top")
                            icfRecommendationHero
                            icfTitleStrip
                            icfFeedPager(width: icfProxy.size.width)
                            Spacer(minLength: 24)
                        }
                        .background(alignment: .top) {
                            GeometryReader { icfInner in
                                Color.clear.preference(
                                    key: ICFHomeScrollOffsetKey.self,
                                    value: icfInner.frame(in: .named("icf.home.scroll")).minY
                                )
                            }
                            .frame(height: 0)
                        }
                    }
                    .coordinateSpace(name: "icf.home.scroll")
                    .onPreferenceChange(ICFHomeScrollOffsetKey.self) { icfValue in
                        let icfDistance = max(0, -icfValue)
                        let icfRange = max(1, icfExpandedHeight - icfCollapsedHeight)
                        let icfRaw = icfDistance / icfRange
                        icfProgress = icfRaw.isFinite ? min(1, max(0, icfRaw)) : 0
                    }
                    .onReceive(NotificationCenter.default.publisher(for: .icfHomeExpandHeader)) { _ in
                        withAnimation(.easeOut(duration: 0.4)) {
                            icfScrollProxy.scrollTo("icf.home.top", anchor: .top)
                        }
                    }
                    }
                    ICFHomeHeader(
                        icfProgress: icfProgress,
                        icfTopInset: icfTopInset,
                        icfExpandedHeight: icfExpandedHeight,
                        icfCollapsedHeight: icfCollapsedHeight,
                        icfOnFunction: icfHandleFunction
                    )
                    if icfProgress.isFinite && icfProgress > 0.5 {
                        Button {
                            withAnimation { icfSecondary = true }
                        } label: {
                            Image(systemName: "rectangle.2.swap")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(Color.black.opacity(0.35))
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("切换样式")
                        .accessibilityIdentifier("home.switchStyle")
                        .padding(.trailing, 14)
                        .padding(.top, icfTopInset + 12)
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: ICFHomeRoute.self) { icfRoute in
                switch icfRoute {
                case .icfAIPoster:
                    ICFAIDrawPosterPage()
                case .icfComicIntro:
                    ICFComicIntroPage()
                case .icfCollage:
                    ICFCollageCategoryPage()
                case .icfSlimming:
                    ICFSlimmingPage()
                case .icfCameraStore:
                    ICFCameraStorePage()
                case .icfAbout:
                    ICFAboutPage()
                }
            }
        }
        .fullScreenCover(isPresented: $icfShowEditor) {
            ICFEditorEntryView(icfEntryFunction: icfEditorEntry, icfInitialImage: nil)
                .environmentObject(icfEnv)
        }
        .fullScreenCover(isPresented: $icfShowSlimming) {
            ICFSlimmingPage()
                .environmentObject(icfEnv)
        }
        .onAppear {
            icfEnv.icfHidesTabBar = false
            Task { await icfEnv.icfRefreshUnread() }
        }
        .onChange(of: icfPath.count) { icfCount in
            icfEnv.icfHidesTabBar = icfCount > 0
        }
        .onReceive(NotificationCenter.default.publisher(for: .icfHomeSwitchStyle)) { _ in
            withAnimation { icfSecondary = true }
        }
    }

    private var icfRecommendationHero: some View {
        let icfHero = ICFHomeFeed.icfFeed.first
        return Button {
            icfHandleFunction(5)
        } label: {
            ZStack(alignment: .bottomLeading) {
                if let icfHero {
                    Image(uiImage: icfHero.icfImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(height: 190)
                        .clipped()
                }
                LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .center, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 6) {
                    Text("今日推荐")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(ICFColors.icfOrange)
                    Text("用 AI 把照片变成电影感海报")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(.white)
                }
                .padding(16)
            }
            .frame(height: 190)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(.horizontal, 16)
            .padding(.top, 10)
        }
        .buttonStyle(.plain)
    }

    private var icfTitleStrip: some View {
        HStack(spacing: 20) {
            Text("A")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
                .overlay(alignment: .bottom) {
                    Capsule().fill(ICFColors.icfOrange).frame(width: 18, height: 2).offset(y: 6)
                }
            Text("本期精选")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(ICFColors.icfMuted)
            Spacer()
            Text("向上滑动收起")
                .font(.system(size: 10))
                .foregroundStyle(Color.white.opacity(0.32))
        }
        .padding(.horizontal, 16)
        .padding(.top, 22)
        .padding(.bottom, 12)
    }

    private func icfFeedPager(width: CGFloat) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 12) {
                ForEach(ICFHomeFeed.icfFeed) { icfItem in
                    Button {
                        icfHandleFunction(icfItem.icfAction)
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Image(uiImage: icfItem.icfImage)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: width - 72, height: (width - 72) * 1.28)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(icfItem.icfTitle)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Text(icfItem.icfCategory)
                                    .font(.system(size: 11))
                                    .foregroundStyle(ICFColors.icfMuted)
                            }
                        }
                        .frame(width: width - 72, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func icfHandleFunction(_ icfID: Int) {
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
                let icfGranted = await icfEnv.icfRequirePhotoAccess()
                guard icfGranted else { return }
                icfPath.append(ICFHomeRoute.icfSlimming)
            }
        case 2, 3, 6, 7:
            guard icfEnv.icfCheckMembershipGate() else { return }
            Task {
                let icfGranted = await icfEnv.icfRequirePhotoAccess()
                guard icfGranted else { return }
                icfEditorEntry = icfID == 6 ? nil : icfID
                icfShowEditor = true
            }
        default:
            break
        }
    }
}

struct ICFHomeHeader: View {
    let icfProgress: CGFloat
    let icfTopInset: CGFloat
    let icfExpandedHeight: CGFloat
    let icfCollapsedHeight: CGFloat
    var icfOnFunction: (Int) -> Void

    private var icfSafeProgress: CGFloat {
        icfProgress.isFinite ? min(1, max(0, icfProgress)) : 0
    }

    private var icfCollapsedOpacity: CGFloat {
        if icfSafeProgress >= 0.9 { return 1 }
        if icfSafeProgress < 0.1 { return 0 }
        return icfSafeProgress
    }

    private var icfExpandedOpacity: CGFloat {
        max(0, 1 - icfSafeProgress / 0.9)
    }

    private var icfCurrentHeight: CGFloat {
        icfCollapsedHeight + (icfExpandedHeight - icfCollapsedHeight) * (1 - icfSafeProgress)
    }

    var body: some View {
        ZStack(alignment: .top) {
            (icfSafeProgress < 0.5 ? ICFColors.icfHeader : ICFColors.icfHomeCollapsed)
                .overlay(Color.black.opacity(icfSafeProgress * 0.5))
                .ignoresSafeArea(edges: .top)
            if icfSafeProgress > 0.1 {
                ICFCollapsedHeader(icfOnFunction: icfOnFunction)
                    .opacity(icfCollapsedOpacity)
                    .allowsHitTesting(icfSafeProgress >= 0.5)
            }
            if icfSafeProgress < 0.95 {
                ICFExpandedHeader(icfOnFunction: icfOnFunction)
                    .opacity(icfExpandedOpacity)
                    .overlay(Color.white.opacity(0.08 * (1 - icfSafeProgress)).allowsHitTesting(false))
                    .allowsHitTesting(icfSafeProgress < 0.5)
            }
        }
        .frame(height: icfCurrentHeight + icfTopInset)
        .clipped()
        .animation(.easeOut(duration: 0.12), value: icfProgress)
    }
}

extension ICFColors {
    static let icfHomeCollapsed = Color(icfHex: 0x010101)
}

struct ICFExpandedHeader: View {
    var icfOnFunction: (Int) -> Void

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                icfBigButton(icfID: 1, icfTitle: "瘦身", icfSymbol: "figure.arms.open")
                icfBigButton(icfID: 11, icfTitle: "故事拼图", icfSymbol: "square.grid.2x2")
            }
            .padding(.top, 14)
            .padding(.horizontal, 16)

            HStack(spacing: 4) {
                ForEach(ICFHomeFeed.icfExpandedFunctions, id: \.self) { icfID in
                    if let icfFunction = ICFHomeFeed.icfFunctions[icfID] {
                        Button {
                            icfOnFunction(icfID)
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: icfFunction.icfSymbol)
                                    .font(.system(size: 25, weight: .light))
                                    .foregroundStyle(.white)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 74)
                            .background(Color.white.opacity(0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)

            HStack {
                Text("胶片感CCD")
                    .font(.system(size: 18, weight: .semibold, design: .serif))
                    .foregroundStyle(.white.opacity(0.9))
                Spacer()
                Text("记录你的旧时光")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.4))
                Button {
                    NotificationCenter.default.post(name: .icfHomeSwitchStyle, object: nil)
                } label: {
                    Image(systemName: "rectangle.2.swap")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Color.white.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("切换样式")
                .accessibilityIdentifier("home.switchStyle")
            }
            .padding(.horizontal, 16)
            Spacer(minLength: 0)
        }
    }

    private func icfBigButton(icfID: Int, icfTitle: String, icfSymbol: String) -> some View {
        Button {
            icfOnFunction(icfID)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icfSymbol)
                    .font(.system(size: 17, weight: .semibold))
                Text(icfTitle)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                LinearGradient(colors: [Color(icfHex: 0x3A2F25), Color(icfHex: 0x2A2420)], startPoint: .leading, endPoint: .trailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct ICFCollapsedHeader: View {
    var icfOnFunction: (Int) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                Button {
                    withAnimation(.easeOut(duration: 0.4)) {
                        // Expansion is driven by scrolling; this button expands by resetting
                        // the scroll position through a notification consumed by the host.
                        NotificationCenter.default.post(name: .icfHomeExpandHeader, object: nil)
                    }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 50, height: 80)
                }
                .buttonStyle(.plain)
                ForEach(ICFHomeFeed.icfCollapsedFunctions, id: \.self) { icfID in
                    if let icfFunction = ICFHomeFeed.icfFunctions[icfID] {
                        Button {
                            icfOnFunction(icfID)
                        } label: {
                            VStack(spacing: 5) {
                                Image(systemName: icfFunction.icfSymbol)
                                    .font(.system(size: 21, weight: .light))
                                    .foregroundStyle(.white)
                                Text(icfFunction.icfTitle)
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                            }
                            .frame(width: 72, height: 80)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 4)
        }
        .padding(.top, 0)
    }
}

extension Notification.Name {
    static let icfHomeExpandHeader = Notification.Name("icf.home.expand.header")
    static let icfHomeSwitchStyle = Notification.Name("icf.home.switch.style")
}
