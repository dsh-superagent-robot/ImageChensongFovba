// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI
import UIKit

struct ICFComicIntroPage: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss
    @AppStorage("icf.comic.tip.shown") private var icfTipShown = false

    @State private var icfShowTip = false
    @State private var icfShowCamera = false
    @State private var icfShowPhotoPicker = false
    @State private var icfSelectedImage: UIImage?
    @State private var icfSourceFromCamera = false
    @State private var icfShowGeneration = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(icfHex: 0xB9D4E3), Color(icfHex: 0xEAD9C9), Color(icfHex: 0x8B9BAB)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(Color.white.opacity(0.35))
                        .frame(height: 330)
                    VStack(spacing: 12) {
                        Image(systemName: "face.smiling.inverse")
                            .font(.system(size: 92, weight: .ultraLight))
                            .foregroundStyle(Color(icfHex: 0x384C5C))
                        Text("一张照片\n生成你的漫画分身")
                            .font(.system(size: 22, weight: .bold, design: .serif))
                            .foregroundStyle(Color(icfHex: 0x2A3742))
                            .multilineTextAlignment(.center)
                            .lineSpacing(4)
                        Text("正脸半身、光线清晰的照片效果更好")
                            .font(.system(size: 11))
                            .foregroundStyle(Color(icfHex: 0x2A3742).opacity(0.55))
                    }
                }
                .padding(.horizontal, 24)
                Spacer()
                HStack(spacing: 14) {
                    icfSourceButton(icfSymbol: "camera.fill", icfTitle: "拍照", icfPrimary: true) {
                        icfPickCamera()
                    }
                    icfSourceButton(icfSymbol: "photo.on.rectangle", icfTitle: "相册", icfPrimary: false) {
                        icfPickAlbum()
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    icfShowTip = true
                } label: {
                    Image(systemName: "questionmark.circle")
                        .foregroundStyle(Color(icfHex: 0x2A3742))
                }
            }
        }
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarBackground(Color(icfHex: 0xD7E3E9), for: .navigationBar)
        .overlay {
            if icfShowTip {
                ICFComicTipView {
                    icfShowTip = false
                    icfTipShown = true
                }
            }
        }
        .onAppear {
            icfEnv.icfHidesTabBar = true
            if !icfTipShown {
                icfShowTip = true
            }
        }
        .fullScreenCover(isPresented: $icfShowCamera) {
            ICFCameraPicker { icfImage in
                icfSelectedImage = icfImage
                icfSourceFromCamera = true
                icfShowGeneration = true
            }
        }
        .icfPhotoPicker(icfIsPresented: $icfShowPhotoPicker) { icfImages in
            if let icfFirst = icfImages.first {
                icfSelectedImage = icfFirst
                icfSourceFromCamera = false
                icfShowGeneration = true
            }
        }
        .navigationDestination(isPresented: $icfShowGeneration) {
            if let icfSelectedImage {
                ICFComicGenerationPage(icfSourceImage: icfSelectedImage, icfSourceFromCamera: icfSourceFromCamera)
                    .environmentObject(icfEnv)
            }
        }
    }

    private func icfSourceButton(icfSymbol: String, icfTitle: String, icfPrimary: Bool, icfAction: @escaping () -> Void) -> some View {
        Button(action: icfAction) {
            HStack(spacing: 8) {
                Image(systemName: icfSymbol)
                    .font(.system(size: 17, weight: .semibold))
                Text(icfTitle)
                    .font(.system(size: 16, weight: .semibold))
            }
            .foregroundStyle(icfPrimary ? .white : Color(icfHex: 0x2A3742))
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(icfPrimary ? Color(icfHex: 0x2A3742) : Color.white.opacity(0.7))
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func icfPickCamera() {
        guard icfEnv.icfCheckMembershipGate() else { return }
        Task {
            guard await icfEnv.icfPermissions.icfEnsureCamera() else { return }
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                icfShowCamera = true
            } else {
                guard await icfEnv.icfRequirePhotoAccess() else { return }
                icfShowPhotoPicker = true
            }
        }
    }

    private func icfPickAlbum() {
        guard icfEnv.icfCheckMembershipGate() else { return }
        Task {
            guard await icfEnv.icfRequirePhotoAccess() else { return }
            icfShowPhotoPicker = true
        }
    }
}

struct ICFComicTipView: View {
    var icfOnClose: () -> Void

    var body: some View {
        GeometryReader { icfProxy in
            ZStack(alignment: .top) {
                Color.black.opacity(0.35)
                    .ignoresSafeArea()
                    .onTapGesture { icfOnClose() }
                VStack(alignment: .leading, spacing: 10) {
                    Text("这样选取照片效果更佳哦")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color(icfHex: 0x2A2A2A))
                    HStack(spacing: 10) {
                        icfTipCard(icfTitle: "正脸半身", icfCorrect: true, icfSymbol: "person.crop.rectangle")
                        icfTipCard(icfTitle: "光线清晰", icfCorrect: true, icfSymbol: "sun.max")
                        icfTipCard(icfTitle: "遮挡脸部", icfCorrect: false, icfSymbol: "face.dashed")
                    }
                }
                .padding(12)
                .frame(width: icfProxy.size.width - 32, height: 160, alignment: .topLeading)
                .background(Color.white.opacity(0.95))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .padding(.top, max(12, icfProxy.safeAreaInsets.top + 49))
                .scaleEffect(1, anchor: .topTrailing)
            }
        }
        .transition(.opacity)
    }

    private func icfTipCard(icfTitle: String, icfCorrect: Bool, icfSymbol: String) -> some View {
        VStack(spacing: 4) {
            ZStack(alignment: .topTrailing) {
                LinearGradient(
                    colors: icfCorrect ? [Color(icfHex: 0xDDE8E2), Color(icfHex: 0x8FA89B)] : [Color(icfHex: 0xE9DAD8), Color(icfHex: 0xB58B86)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                Image(systemName: icfSymbol)
                    .font(.system(size: 24, weight: .light))
                    .foregroundStyle(.white.opacity(0.8))
                    .frame(width: 90, height: 88)
                Image(systemName: icfCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(icfCorrect ? Color(icfHex: 0x35C06A) : Color(icfHex: 0xE95D58))
                    .padding(4)
            }
            .frame(width: 90, height: 88)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            Text(icfTitle)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(Color(icfHex: 0x2A2A2A))
        }
        .frame(width: 90, height: 120)
    }
}

struct ICFComicGenerationPage: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss

    let icfSourceImage: UIImage
    let icfSourceFromCamera: Bool

    @State private var icfResultImage: UIImage?
    @State private var icfIsGenerating = false
    @State private var icfIsSaving = false
    @State private var icfShowOriginal = false

    var body: some View {
        GeometryReader { icfProxy in
            VStack(spacing: 0) {
                ZStack {
                    if let icfResultImage {
                        Image(uiImage: icfResultImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                    } else {
                        Image(uiImage: icfSourceImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                    }
                    if icfShowOriginal {
                        Image(uiImage: icfSourceImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .transition(.opacity)
                    }
                }
                .frame(maxWidth: icfProxy.size.width - 32, maxHeight: icfProxy.size.height - 140)
                .overlay(alignment: .bottomTrailing) {
                    if icfResultImage != nil {
                        Button {
                        } label: {
                            Image(systemName: "eye.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(Color.black.opacity(0.5))
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .padding(.trailing, 16)
                        .padding(.bottom, 16)
                        .onLongPressGesture(minimumDuration: 0.1, maximumDistance: 20, pressing: { icfPressing in
                            withAnimation(.easeOut(duration: 0.08)) { icfShowOriginal = icfPressing }
                        }, perform: {})
                        .accessibilityLabel("按住对比原图")
                    }
                }
                Spacer(minLength: 0)
                Button {
                    if icfResultImage == nil {
                        Task { await icfGenerate() }
                    } else {
                        Task { await icfSave() }
                    }
                } label: {
                    Text(icfResultImage == nil ? "立即生成" : "保存图片")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Image(uiImage: ICFButtonBackgroundArt.icfImage()).resizable())
                        .clipShape(RoundedRectangle(cornerRadius: 0))
                }
                .buttonStyle(.plain)
                .disabled(icfIsGenerating || icfIsSaving)
            }
            .frame(width: icfProxy.size.width)
            .background(Color.white.ignoresSafeArea())
        }
        .navigationTitle("生成漫画")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbarBackground(.white, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .overlay {
            if icfIsGenerating || icfIsSaving {
                ZStack {
                    Color.black.opacity(0.25).ignoresSafeArea()
                    HStack(spacing: 10) {
                        ProgressView().tint(.white)
                        Text(icfIsGenerating ? "制作中，请稍后..." : "保存中，请稍后...")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(Color.black.opacity(0.75))
                    .clipShape(Capsule())
                }
            }
        }
        .onAppear {
            icfEnv.icfHidesTabBar = true
        }
    }

    private func icfGenerate() async {
        guard !icfIsGenerating else { return }
        guard icfEnv.icfCheckMembershipGate() else { return }
        guard let icfData = icfSourceImage.jpegData(compressionQuality: 1.0) else {
            icfEnv.icfShowToast("图片读取失败，请重新选择", icfIsError: true)
            return
        }
        icfIsGenerating = true
        defer { icfIsGenerating = false }
        do {
            let icfPayload = try await icfEnv.icfGeneration.icfGenerateComic(icfImageData: icfData)
            icfResultImage = UIImage(data: icfPayload.icfImageData)
        } catch ICFAppError.icfPaywallRequired {
            icfEnv.icfPresentPaywall()
        } catch {
            icfEnv.icfShowToast(error.localizedDescription, icfIsError: true)
        }
    }

    private func icfSave() async {
        guard let icfResultImage else { return }
        guard icfEnv.icfCheckMembershipGate() else { return }
        icfIsSaving = true
        defer { icfIsSaving = false }
        do {
            let icfGranted = await icfEnv.icfPermissions.icfEnsurePhotoAdd()
            guard icfGranted else { return }
            if icfSourceFromCamera {
                try await ICFAlbumStore.icfSaveToPhotoLibrary(icfImage: icfSourceImage, icfLocation: nil)
            }
            try await ICFAlbumStore.icfSaveToPhotoLibrary(icfImage: icfResultImage, icfLocation: nil)
            icfEnv.icfShowToast("保存成功")
        } catch {
            icfEnv.icfShowToast("保存失败，请稍后重试", icfIsError: true)
        }
    }
}

enum ICFButtonBackgroundArt {
    static func icfImage() -> UIImage {
        let icfSize = CGSize(width: 400, height: 52)
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = true
        return UIGraphicsImageRenderer(size: icfSize, format: icfFormat).image { icfContext in
            let icfGradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [UIColor(red: 0.11, green: 0.11, blue: 0.11, alpha: 1).cgColor,
                         UIColor(red: 0.29, green: 0.22, blue: 0.16, alpha: 1).cgColor] as CFArray,
                locations: [0, 1]
            )
            if let icfGradient {
                icfContext.cgContext.drawLinearGradient(icfGradient, start: .zero, end: CGPoint(x: icfSize.width, y: 0), options: [])
            }
        }
    }
}
