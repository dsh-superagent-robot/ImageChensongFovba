// Architecture: MVIStateMachine
// Layer: Presentation
import AVKit
import Photos
import SwiftUI
import UIKit

struct ICFPhotoResultView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss
    let icfPhoto: UIImage

    @State private var icfShowShare = false
    @State private var icfShowEditor = false

    var body: some View {
        GeometryReader { icfProxy in
            VStack(spacing: 0) {
                Text("照片")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(height: 44)
                Spacer(minLength: 0)
                Image(uiImage: icfPhoto)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: icfProxy.size.width - 24)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                Button {
                    icfShowShare = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(Color.white.opacity(0.1))
                        .clipShape(Circle())
                }
                .padding(.top, 10)
                Spacer(minLength: 0)
                HStack(spacing: 0) {
                    icfAction(icfSymbol: "square.and.arrow.down", icfTitle: "保存") { icfSave() }
                    icfAction(icfSymbol: "arrow.uturn.backward", icfTitle: "返回") { icfDismiss() }
                    icfAction(icfSymbol: "wand.and.stars", icfTitle: "去修图") { icfShowEditor = true }
                    icfAction(icfSymbol: "square.and.arrow.up", icfTitle: "分享") { icfShowShare = true }
                }
                .padding(.bottom, max(8, icfProxy.safeAreaInsets.bottom))
            }
            .background(Color(icfHex: 0x151412).ignoresSafeArea())
        }
        .sheet(isPresented: $icfShowShare) {
            ICFShareSheet(icfItems: [icfPhoto])
        }
        .fullScreenCover(isPresented: $icfShowEditor) {
            ICFEditorEntryView(icfEntryFunction: nil, icfInitialImage: icfPhoto)
                .environmentObject(icfEnv)
        }
    }

    private func icfAction(icfSymbol: String, icfTitle: String, icfAction: @escaping () -> Void) -> some View {
        Button(action: icfAction) {
            VStack(spacing: 5) {
                Image(systemName: icfSymbol)
                    .font(.system(size: 18, weight: .medium))
                Text(icfTitle)
                    .font(.system(size: 10))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func icfSave() {
        guard icfEnv.icfCheckMembershipGate() else { return }
        Task {
            do {
                try await icfEnv.icfSaveImageToPhotoLibrary(icfPhoto)
                icfEnv.icfShowToast("保存成功")
            } catch {
                icfEnv.icfShowToast(error.localizedDescription, icfIsError: true)
            }
        }
    }
}

struct ICFVideoResultView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss
    let icfVideoURL: URL

    @State private var icfPlayer: AVPlayer?
    @State private var icfIsPlaying = true
    @State private var icfShowShare = false
    @State private var icfDuration: Double = 0

    var body: some View {
        GeometryReader { icfProxy in
            VStack(spacing: 0) {
                Text("视频")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(height: 44)
                Spacer()
                ZStack {
                    if let icfPlayer {
                        ICFVideoPlayerSurface(icfPlayer: icfPlayer)
                    }
                    Button {
                        icfTogglePlayback()
                    } label: {
                        Image(systemName: icfIsPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 46, height: 46)
                            .background(Color.black.opacity(0.4))
                            .clipShape(Circle())
                    }
                    .opacity(icfIsPlaying ? 0.01 : 1)
                }
                .frame(maxHeight: icfProxy.size.height * 0.66)
                HStack {
                    Text(icfTime(icfDuration))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                Spacer()
                HStack(spacing: 0) {
                    icfAction(icfSymbol: "square.and.arrow.down", icfTitle: "保存") { icfSave() }
                    icfAction(icfSymbol: "arrow.uturn.backward", icfTitle: "返回") { icfDismiss() }
                    icfAction(icfSymbol: "square.and.arrow.up", icfTitle: "分享") { icfShowShare = true }
                }
                .padding(.bottom, max(8, icfProxy.safeAreaInsets.bottom))
            }
            .background(Color(icfHex: 0x151412).ignoresSafeArea())
        }
        .onAppear {
            let icfNewPlayer = AVPlayer(url: icfVideoURL)
            icfPlayer = icfNewPlayer
            icfNewPlayer.play()
            icfIsPlaying = true
            let icfItem = AVURLAsset(url: icfVideoURL)
            Task {
                icfDuration = (try? await icfItem.load(.duration))?.seconds ?? 0
            }
        }
        .onDisappear {
            icfPlayer?.pause()
        }
        .sheet(isPresented: $icfShowShare) {
            ICFShareSheet(icfItems: [icfVideoURL])
        }
    }

    private func icfTogglePlayback() {
        if icfIsPlaying {
            icfPlayer?.pause()
        } else {
            icfPlayer?.play()
        }
        icfIsPlaying.toggle()
    }

    private func icfAction(icfSymbol: String, icfTitle: String, icfAction: @escaping () -> Void) -> some View {
        Button(action: icfAction) {
            VStack(spacing: 5) {
                Image(systemName: icfSymbol).font(.system(size: 18, weight: .medium))
                Text(icfTitle).font(.system(size: 10))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func icfSave() {
        guard icfEnv.icfCheckMembershipGate() else { return }
        Task {
            do {
                try await ICFAlbumStore.icfSaveVideoToPhotoLibrary(icfURL: icfVideoURL)
                icfEnv.icfShowToast("保存成功")
            } catch {
                icfEnv.icfShowToast(error.localizedDescription, icfIsError: true)
            }
        }
    }

    private func icfTime(_ icfSeconds: Double) -> String {
        let icfTotal = Int(icfSeconds.rounded())
        return String(format: "%02d:%02d", icfTotal / 60, icfTotal % 60)
    }
}

struct ICFVideoPlayerSurface: UIViewRepresentable {
    let icfPlayer: AVPlayer

    func makeUIView(context: Context) -> ICFPlayerUIView {
        let icfView = ICFPlayerUIView()
        icfView.icfConfigure(icfPlayer: icfPlayer)
        return icfView
    }

    func updateUIView(_ uiView: ICFPlayerUIView, context: Context) {
        uiView.icfConfigure(icfPlayer: icfPlayer)
    }
}

final class ICFPlayerUIView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }
    private var icfPlayerLayer: AVPlayerLayer { layer as! AVPlayerLayer }

    func icfConfigure(icfPlayer: AVPlayer) {
        icfPlayerLayer.player = icfPlayer
        icfPlayerLayer.videoGravity = .resizeAspect
    }
}

struct ICFGIFResultView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss
    let icfVideoURL: URL?
    let icfInitialGIF: Data?

    @State private var icfSpeed = 1.0
    @State private var icfText = ""
    @State private var icfGIFData: Data?
    @State private var icfPreview: UIImage?
    @State private var icfIsWorking = false

    init(icfVideoURL: URL?, icfInitialGIF: Data? = nil) {
        self.icfVideoURL = icfVideoURL
        self.icfInitialGIF = icfInitialGIF
    }

    var body: some View {
        GeometryReader { icfProxy in
            VStack(spacing: 0) {
                HStack {
                    Button { icfDismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.black)
                            .frame(width: 44, height: 44)
                    }
                    Spacer()
                    Text("表情包")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.black)
                    Spacer()
                    Color.clear.frame(width: 44, height: 44)
                }
                .padding(.horizontal, 8)
                Spacer()
                ZStack {
                    if let icfPreview {
                        Image(uiImage: icfPreview)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxWidth: icfProxy.size.width - 48, maxHeight: icfProxy.size.height * 0.5)
                    } else {
                        ProgressView().tint(.black)
                    }
                }
                Spacer()
                HStack(spacing: 12) {
                    icfSegment("正常", icfActive: icfSpeed == 1) { icfSpeed = 1; icfRegenerate() }
                    icfSegment("变速", icfActive: icfSpeed == 2) { icfSpeed = 2; icfRegenerate() }
                    icfSegment("加文字", icfActive: !icfText.isEmpty) { }
                }
                .padding(.bottom, 12)
                HStack(spacing: 8) {
                    TextField("输入文字（最多 8 字）", text: Binding(
                        get: { icfText },
                        set: { icfNewValue in
                            icfText = String(icfNewValue.prefix(8))
                            icfRegenerate()
                        }
                    ))
                    .font(.system(size: 13))
                    .padding(.horizontal, 12)
                    .frame(height: 40)
                    .background(ICFColors.icfPaper)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    Text("\(icfText.count)/8")
                        .font(.system(size: 10))
                        .foregroundStyle(.gray)
                }
                .padding(.horizontal, 16)
                Button {
                    icfSave()
                } label: {
                    Text("保存到相册")
                }
                .buttonStyle(ICFPrimaryButtonStyle(icfBackground: Color.black, icfForeground: .white, icfHeight: 48))
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, max(12, icfProxy.safeAreaInsets.bottom))
            }
            .background(Color.white.ignoresSafeArea())
        }
        .onAppear {
            Task { await icfPrepare() }
        }
    }

    private func icfSegment(_ icfTitle: String, icfActive: Bool, icfAction: @escaping () -> Void) -> some View {
        Button(action: icfAction) {
            Text(icfTitle)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.black)
                .padding(.horizontal, 18)
                .frame(height: 34)
                .background(icfActive ? ICFColors.icfPaper : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func icfPrepare() async {
        if let icfInitialGIF {
            icfGIFData = icfInitialGIF
            icfPreview = UIImage(data: icfInitialGIF)
            return
        }
        guard let icfVideoURL else { return }
        icfIsWorking = true
        let icfData = await ICFGIFMaker.icfMakeGIF(icfVideoURL: icfVideoURL, icfSpeed: icfSpeed, icfText: icfText)
        icfGIFData = icfData
        if let icfData, let icfFirst = UIImage(data: icfData) {
            icfPreview = icfFirst
        } else if let icfFrame = await ICFGIFMaker.icfFirstFrame(icfVideoURL) {
            icfPreview = icfFrame
        }
        icfIsWorking = false
    }

    private func icfRegenerate() {
        guard !icfIsWorking else { return }
        icfIsWorking = true
        Task {
            let icfData: Data?
            if let icfVideoURL {
                icfData = await ICFGIFMaker.icfMakeGIF(icfVideoURL: icfVideoURL, icfSpeed: icfSpeed, icfText: icfText)
            } else {
                icfData = ICFGIFMaker.icfMakeSimulatedGIF(icfSpeed: icfSpeed, icfText: icfText)
            }
            icfGIFData = icfData
            if let icfData, let icfFirst = UIImage(data: icfData) {
                icfPreview = icfFirst
            }
            icfIsWorking = false
        }
    }

    private func icfSave() {
        guard icfEnv.icfCheckMembershipGate() else { return }
        guard let icfGIFData else {
            icfEnv.icfShowToast("表情包生成失败，请稍后重试", icfIsError: true)
            return
        }
        Task {
            do {
                try await ICFAlbumStore.icfSaveGIFToPhotoLibrary(icfData: icfGIFData)
                icfEnv.icfShowToast("保存成功")
            } catch {
                icfEnv.icfShowToast(error.localizedDescription, icfIsError: true)
            }
        }
    }
}

struct ICFAlbumGalleryView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss
    @State private var icfFilter = 0
    @State private var icfPreview: ICFAlbumEntry?

    private var icfItems: [ICFAlbumEntry] {
        switch icfFilter {
        case 1: icfEnv.icfAlbum.icfEntries.filter { $0.icfKind == "photo" }
        case 2: icfEnv.icfAlbum.icfEntries.filter { $0.icfKind == "video" }
        default: icfEnv.icfAlbum.icfEntries
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ICFColors.icfInk.ignoresSafeArea()
                if icfItems.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 42, weight: .ultraLight))
                            .foregroundStyle(.white.opacity(0.35))
                        Text("没有照片和视频")
                            .font(.system(size: 14))
                            .foregroundStyle(ICFColors.icfMuted)
                    }
                } else {
                    ScrollView {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 3), spacing: 4) {
                            ForEach(icfItems) { icfEntry in
                                Button {
                                    icfPreview = icfEntry
                                } label: {
                                    ZStack(alignment: .bottomLeading) {
                                        if let icfThumb = icfEnv.icfAlbum.icfThumbnail(for: icfEntry) {
                                            Image(uiImage: icfThumb)
                                                .resizable()
                                                .aspectRatio(contentMode: .fill)
                                        } else {
                                            Color.white.opacity(0.08)
                                        }
                                        if icfEntry.icfKind == "video" {
                                            Image(systemName: "video.fill")
                                                .font(.system(size: 11))
                                                .foregroundStyle(.white)
                                                .padding(5)
                                        }
                                    }
                                    .frame(height: 120)
                                    .clipped()
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button {
                                        icfExport(icfEntry)
                                    } label: {
                                        Label("导出到相册", systemImage: "square.and.arrow.down")
                                    }
                                    Button(role: .destructive) {
                                        icfEnv.icfAlbum.icfDelete(icfEntry)
                                    } label: {
                                        Label("删除", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .padding(4)
                    }
                }
            }
            .navigationTitle("本地相册")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Picker("", selection: $icfFilter) {
                        Text("全部").tag(0)
                        Text("照片").tag(1)
                        Text("视频").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 160)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { icfDismiss() }
                }
            }
            .icfNavigationChrome()
        }
        .sheet(item: $icfPreview) { icfEntry in
            if let icfURL = icfEntry.icfFileURL {
                if icfEntry.icfKind == "video" {
                    ICFVideoResultView(icfVideoURL: icfURL)
                        .environmentObject(icfEnv)
                } else if let icfImage = UIImage(contentsOfFile: icfURL.path) {
                    ICFPhotoResultView(icfPhoto: icfImage)
                        .environmentObject(icfEnv)
                }
            }
        }
    }

    private func icfExport(_ icfEntry: ICFAlbumEntry) {
        guard icfEnv.icfCheckMembershipGate() else { return }
        guard let icfURL = icfEntry.icfFileURL else { return }
        Task {
            do {
                if icfEntry.icfKind == "video" {
                    try await ICFAlbumStore.icfSaveVideoToPhotoLibrary(icfURL: icfURL)
                } else if let icfImage = UIImage(contentsOfFile: icfURL.path) {
                    try await icfEnv.icfSaveImageToPhotoLibrary(icfImage)
                }
                icfEnv.icfShowToast("导出成功")
            } catch {
                icfEnv.icfShowToast(error.localizedDescription, icfIsError: true)
            }
        }
    }
}
