// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI
import UIKit

struct ICFAIDrawPosterPage: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @State private var icfIsPicking = false
    @State private var icfSourceImage: UIImage?
    @State private var icfShowParams = false
    @State private var icfTip: String?

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(icfHex: 0x2C2340), Color(icfHex: 0x120F18), Color(icfHex: 0x0B090E)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            RadialGradient(colors: [Color(icfHex: 0x8A6FD1).opacity(0.5), .clear], center: .init(x: 0.7, y: 0.28), startRadius: 10, endRadius: 360)
                .ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    Spacer().frame(height: 18)
                    Text("AI 百变风")
                        .font(.system(size: 34, weight: .bold, design: .serif))
                        .foregroundStyle(.white)
                    Text("上传一张照片，让 AI 为你换一种画风")
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.65))
                    ZStack {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(Color.white.opacity(0.07))
                        Image(systemName: "wand.and.stars")
                            .font(.system(size: 84, weight: .ultraLight))
                            .foregroundStyle(.white.opacity(0.55))
                        VStack {
                            Spacer()
                            HStack(spacing: 8) {
                                ForEach(ICFDrawStyle.icfAll) { icfStyle in
                                    Circle()
                                        .fill(
                                            LinearGradient(
                                                colors: icfStyle.icfColors.map { Color(icfHex: $0) },
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 30, height: 30)
                                        .overlay { Circle().stroke(Color.white.opacity(0.4), lineWidth: 1) }
                                }
                            }
                            .padding(.bottom, 16)
                        }
                    }
                    .frame(height: 260)
                    VStack(spacing: 10) {
                        icfStep(1, "选择照片", "从相册选择一张清晰的人像或风景")
                        icfStep(2, "挑选风格", "复古、动漫、油画、水彩、赛博霓虹")
                        icfStep(3, "生成作品", "AI 生成后可保存、举报或再来一张")
                    }
                    Button {
                        icfStart()
                    } label: {
                        Text("上传照片，开始创作")
                    }
                    .buttonStyle(ICFPrimaryButtonStyle(icfBackground: ICFColors.icfOrange, icfForeground: .black, icfHeight: 52))
                    .padding(.bottom, 30)
                }
                .padding(.horizontal, 22)
            }
            .contentShape(Rectangle())
        }
        .navigationTitle("AI百变风")
        .navigationBarTitleDisplayMode(.inline)
        .icfNavigationChrome()
        .contentShape(Rectangle())
        .onTapGesture { icfStart() }
        .icfPhotoPicker(icfIsPresented: $icfIsPicking) { icfImages in
            if let icfFirst = icfImages.first {
                icfSourceImage = icfFirst
                icfShowParams = true
            }
        }
        .navigationDestination(isPresented: $icfShowParams) {
            if let icfSourceImage {
                ICFAIDrawParamPage(icfSourceImage: icfSourceImage, icfPrefillStyleID: nil, icfPrefillSize: nil)
                    .environmentObject(icfEnv)
            }
        }
        .overlay(alignment: .top) {
            if let icfTip {
                Text(icfTip)
                    .font(.system(size: 12))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.7))
                    .clipShape(Capsule())
                    .padding(.top, 8)
            }
        }
    }

    private func icfStep(_ icfIndex: Int, _ icfTitle: String, _ icfSubtitle: String) -> some View {
        HStack(spacing: 12) {
            Text("\(icfIndex)")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.black)
                .frame(width: 24, height: 24)
                .background(ICFColors.icfOrange)
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(icfTitle)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                Text(icfSubtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.5))
            }
            Spacer()
        }
        .padding(12)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func icfStart() {
        Task {
            let icfGranted = await icfEnv.icfRequirePhotoAccess()
            if icfGranted {
                icfIsPicking = true
            }
        }
    }
}

struct ICFAIDrawParamPage: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss

    let icfPrefillStyleID: String?
    let icfPrefillSize: String?
    @State private var icfImage: UIImage
    @State private var icfStyleID: String?
    @State private var icfSize: ICFDrawSize?
    @State private var icfFreedom: Double = 70
    @State private var icfIsPicking = false
    @State private var icfIsGenerating = false
    @State private var icfGeneratedImage: UIImage?
    @State private var icfShowOverlay = false
    @State private var icfShowRecords = false
    @State private var icfCreatedRecordID: UUID?

    init(icfSourceImage: UIImage, icfPrefillStyleID: String?, icfPrefillSize: String?) {
        self.icfPrefillStyleID = icfPrefillStyleID
        self.icfPrefillSize = icfPrefillSize
        _icfImage = State(initialValue: icfSourceImage)
        _icfStyleID = State(initialValue: icfPrefillStyleID)
        _icfSize = State(initialValue: ICFDrawSize(rawValue: icfPrefillSize ?? "") ?? nil)
    }

    var body: some View {
        ZStack(alignment: .top) {
            ICFColors.icfParameterBackground.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    icfImageHeader
                    icfSectionHeader("选择风格")
                    icfStyleRow
                    icfSectionHeader("选择图片尺寸")
                    icfSizeRow
                    icfSectionHeader("自由度")
                    icfFreedomRow
                    Spacer(minLength: 120)
                }
            }
            if icfShowOverlay {
                icfGenerationOverlay
                    .transition(.opacity)
            }
        }
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 10) {
                Button("重新上传") {
                    Task {
                        if await icfEnv.icfRequirePhotoAccess() { icfIsPicking = true }
                    }
                }
                .buttonStyle(ICFCapsuleButtonStyle(icfBackground: Color(icfHex: 0xF1F0F4), icfForeground: Color(icfHex: 0x222222), icfBorder: Color(icfHex: 0xE2E1E6)))
                Button {
                    Task { await icfGenerate() }
                } label: {
                    Text(icfIsGenerating ? "生成中…" : "开始制作")
                }
                .buttonStyle(ICFCapsuleButtonStyle(icfBackground: ICFColors.icfOrange, icfForeground: .black))
                .disabled(icfIsGenerating)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .background(Color(icfHex: 0xF8F7FB).ignoresSafeArea(edges: .bottom))
        }
        .navigationTitle("AI 绘画")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbarBackground(Color(icfHex: 0xF8F7FB), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .icfPhotoPicker(icfIsPresented: $icfIsPicking) { icfImages in
            if let icfFirst = icfImages.first {
                icfImage = icfFirst
            }
        }
        .navigationDestination(isPresented: $icfShowRecords) {
            ICFAIDrawRecordsPage()
                .environmentObject(icfEnv)
        }
        .onAppear {
            if let icfPrefillStyleID, ICFDrawStyle.icfAll.contains(where: { $0.id == icfPrefillStyleID }) {
                icfStyleID = icfPrefillStyleID
            }
            if let icfPrefillSize, ICFDrawSize(rawValue: icfPrefillSize) != nil {
                icfSize = ICFDrawSize(rawValue: icfPrefillSize)
            }
        }
    }

    private var icfImageHeader: some View {
        Button {
            Task {
                if await icfEnv.icfRequirePhotoAccess() { icfIsPicking = true }
            }
        } label: {
            HStack(spacing: 12) {
                Image(uiImage: icfImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 76, height: 76)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text("原图")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.8))
                    Text("点击更换照片")
                        .font(.system(size: 11))
                        .foregroundStyle(ICFColors.icfMuted)
                }
                Spacer()
                Image(systemName: "plus.circle")
                    .font(.system(size: 20, weight: .light))
                    .foregroundStyle(Color.black.opacity(0.55))
            }
            .padding(10)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
            .padding(.horizontal, 16)
            .padding(.top, 12)
        }
        .buttonStyle(.plain)
    }

    private func icfSectionHeader(_ icfTitle: String) -> some View {
        HStack {
            Text(icfTitle)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.7))
            Spacer()
        }
        .frame(height: 45)
        .padding(.horizontal, 20)
        .padding(.trailing, 45)
    }

    private var icfStyleRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(ICFDrawStyle.icfAll) { icfStyle in
                    Button {
                        icfStyleID = icfStyle.id
                    } label: {
                        VStack(spacing: 5) {
                            ZStack {
                                LinearGradient(
                                    colors: icfStyle.icfColors.map { Color(icfHex: $0) },
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                                Image(systemName: "wand.and.stars")
                                    .font(.system(size: 20, weight: .light))
                                    .foregroundStyle(.white.opacity(0.85))
                            }
                            .frame(width: 62, height: 62)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            Text(icfStyle.icfName)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(Color.black.opacity(0.7))
                        }
                        .padding(6)
                        .background(icfStyleID == icfStyle.id ? Color.white : Color(icfHex: 0xF9FAFC))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(icfStyleID == icfStyle.id ? ICFColors.icfOrange : Color.clear, lineWidth: 1.5)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
        .frame(height: 86)
    }

    private var icfSizeRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(ICFDrawSize.allCases) { icfItem in
                    Button {
                        icfSize = icfItem
                    } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color(icfHex: 0xE7E4EE))
                                .frame(width: 60 * icfItem.icfRatio, height: 60)
                            Text(icfItem.icfName)
                                .font(.system(size: 9))
                                .foregroundStyle(.white)
                                .padding(2)
                        }
                        .padding(6)
                        .background(icfSize == icfItem ? Color.white : Color(icfHex: 0xF9FAFC))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(icfSize == icfItem ? ICFColors.icfOrange : Color.clear, lineWidth: 1.5)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
        .frame(height: 86)
    }

    private var icfFreedomRow: some View {
        HStack(spacing: 12) {
            Slider(value: $icfFreedom, in: 0...100, step: 1)
                .tint(ICFColors.icfOrange)
            Text("\(Int(icfFreedom))")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.65))
                .frame(width: 28)
        }
        .padding(.horizontal, 20)
        .frame(height: 44)
    }

    private var icfGenerationOverlay: some View {
        ZStack {
            Color.white.opacity(0.5)
                .ignoresSafeArea()
            VStack(spacing: 12) {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(Color(icfHex: 0xB5BAC9))
                    .scaleEffect(1.25)
                Text("正在生成作品")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.7))
                Text("中途离开不会中断进程，\n可稍后去个人中心\n我的绘画查看")
                    .font(.system(size: 12))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .foregroundStyle(Color.black.opacity(0.55))
                Button("立即查看") {
                    icfShowOverlay = false
                    icfShowRecords = true
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.black)
                .frame(width: 150, height: 40)
                .background(Color.white)
                .clipShape(Capsule())
                .padding(.top, 6)
            }
            .padding(28)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: .black.opacity(0.12), radius: 20, y: 10)
        }
    }

    private func icfGenerate() async {
        guard !icfIsGenerating else { return }
        guard let icfStyle = ICFDrawStyle.icfAll.first(where: { $0.id == icfStyleID }) else {
            icfEnv.icfShowToast("请选择风格")
            return
        }
        guard let icfSize else {
            icfEnv.icfShowToast("请选择图片尺寸")
            return
        }
        icfIsGenerating = true
        defer { icfIsGenerating = false }
        guard let icfData = icfImage.jpegData(compressionQuality: 0.9) else {
            icfEnv.icfShowToast("图片读取失败，请重新选择", icfIsError: true)
            return
        }
        do {
            let icfPayload = try await icfEnv.icfGeneration.icfGenerate(
                icfImageData: icfData,
                icfStyle: icfStyle,
                icfSize: icfSize,
                icfFreedom: Int(icfFreedom.rounded())
            )
            guard let icfRaw = UIImage(data: icfPayload.icfImageData) else {
                throw ICFAppError.icfInvalidImage
            }
            let icfCropped = ICFImageEngine.icfCenterCrop(icfRaw, icfRatio: icfSize.icfRatio)
            icfGeneratedImage = icfCropped
            try await icfCreateRecord(icfImage: icfCropped, icfStyle: icfStyle, icfSize: icfSize)
            withAnimation { icfShowOverlay = true }
        } catch ICFAppError.icfPaywallRequired {
            icfEnv.icfPresentPaywall()
        } catch {
            icfEnv.icfShowToast(error.localizedDescription, icfIsError: true)
        }
    }

    private func icfCreateRecord(icfImage: UIImage, icfStyle: ICFDrawStyle, icfSize: ICFDrawSize) async throws {
        let icfID = UUID()
        guard let icfJPEG = icfImage.jpegData(compressionQuality: 0.92) else {
            throw ICFAppError.icfInvalidImage
        }
        let icfFileName = try icfEnv.icfSaveDrawingImage(icfID: icfID, icfData: icfJPEG)
        let icfRecord = ICFRecord(
            id: icfID,
            icfKind: "drawing",
            icfTitle: "\(icfStyle.icfName) · \(icfSize.icfName)",
            icfAttributes: [
                "styleID": icfStyle.id,
                "styleName": icfStyle.icfName,
                "size": icfSize.rawValue,
                "status": "已完成",
                "imageFileName": icfFileName
            ],
            icfCreatedAt: Date()
        )
        _ = try await icfEnv.icfSaveRecord(icfRecord)
        NotificationCenter.default.post(name: .icfDrawingRecordsChanged, object: nil)
    }
}

struct ICFAIDrawRecordsPage: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @State private var icfConfirmDeleteAll = false
    @State private var icfRefreshToken = UUID()

    var body: some View {
        ZStack {
            ICFColors.icfParameterBackground.ignoresSafeArea()
            if icfEnv.icfDrawings.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 44, weight: .ultraLight))
                        .foregroundStyle(Color.black.opacity(0.25))
                    Text("暂无AI生图记录")
                        .font(.system(size: 14))
                        .foregroundStyle(ICFColors.icfMuted)
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(icfEnv.icfDrawings) { icfRecord in
                            NavigationLink {
                                ICFAIDrawDetailPage(icfRecordID: icfRecord.id)
                                    .environmentObject(icfEnv)
                            } label: {
                                HStack(spacing: 12) {
                                    if let icfURL = icfEnv.icfDrawingImageURL(for: icfRecord),
                                       let icfImage = UIImage(contentsOfFile: icfURL.path) {
                                        Image(uiImage: icfImage)
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                            .frame(width: 72, height: 72)
                                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    }
                                    VStack(alignment: .leading, spacing: 5) {
                                        Text(icfRecord.icfAttributes["styleName"] ?? icfRecord.icfTitle)
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(Color.black.opacity(0.8))
                                        Text(icfRecord.icfCreatedAt.icfDateText)
                                            .font(.system(size: 11))
                                            .foregroundStyle(ICFColors.icfMuted)
                                        Text(icfRecord.icfAttributes["status"] ?? "已完成")
                                            .font(.system(size: 11))
                                            .foregroundStyle(ICFColors.icfOrange)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(Color.black.opacity(0.2))
                                }
                                .padding(10)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                    Text("没有更多")
                        .font(.system(size: 10))
                        .foregroundStyle(ICFColors.icfPale)
                        .padding(.bottom, 20)
                }
                .refreshable {
                    if let icfLoaded = try? await icfEnv.icfFeature.icfLoad() {
                        icfEnv.icfRefreshAfterChange(icfLoaded)
                    }
                }
            }
        }
        .navigationTitle("AI生图记录")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !icfEnv.icfDrawings.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        icfConfirmDeleteAll = true
                    } label: {
                        Image(systemName: "trash")
                    }
                }
            }
        }
        .alert("您确定要删除所有绘画记录吗？", isPresented: $icfConfirmDeleteAll) {
            Button("取消", role: .cancel) {}
            Button("确定", role: .destructive) { icfDeleteAll() }
        }
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbarBackground(ICFColors.icfParameterBackground, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .id(icfRefreshToken)
        .onReceive(NotificationCenter.default.publisher(for: .icfDrawingRecordsChanged)) { _ in
            icfRefreshToken = UUID()
        }
    }

    private func icfDeleteAll() {
        Task {
            do {
                for icfRecord in icfEnv.icfDrawings {
                    icfEnv.icfDeleteDrawingImage(icfRecord)
                    _ = try await icfEnv.icfDeleteRecord(icfRecord.id)
                }
                icfEnv.icfShowToast("删除完成")
                icfRefreshToken = UUID()
            } catch {
                icfEnv.icfShowToast(error.localizedDescription, icfIsError: true)
            }
        }
    }
}

struct ICFAIDrawDetailPage: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss

    let icfRecordID: UUID
    @State private var icfShowReport = false
    @State private var icfShowDelete = false
    @State private var icfShowNewParams = false
    @State private var icfNewImage: UIImage?
    @State private var icfIsPicking = false
    @State private var icfIsSaving = false

    private var icfRecord: ICFRecord? {
        icfEnv.icfSnapshot.icfRecords.first(where: { $0.id == icfRecordID })
    }

    var body: some View {
        ZStack {
            ICFColors.icfParameterBackground.ignoresSafeArea()
            if let icfRecord {
                let icfImageURL = icfEnv.icfDrawingImageURL(for: icfRecord)
                let icfImage = icfImageURL.flatMap { UIImage(contentsOfFile: $0.path) }
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        ZStack(alignment: .bottomTrailing) {
                            if let icfImage {
                                Image(uiImage: icfImage)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(maxWidth: .infinity)
                                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            } else {
                                RoundedRectangle(cornerRadius: 22)
                                    .fill(Color.white.opacity(0.3))
                                    .frame(height: 280)
                            }
                            if icfRecord.icfAttributes["reportedAt"] == nil {
                                Button("反馈举报") { icfShowReport = true }
                                    .font(.system(size: 12))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10)
                                    .frame(height: 28)
                                    .background(Color.black.opacity(0.23))
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                    .padding(10)
                            }
                        }
                        VStack(spacing: 0) {
                            icfInfoRow("创建时间", icfRecord.icfCreatedAt.icfDateText, Color(icfHex: 0xEE9035), 2)
                            icfInfoRow("风格选择", icfRecord.icfAttributes["styleName"] ?? "-", Color(icfHex: 0xE95D58), 4)
                            icfInfoRow("生成状态", icfRecord.icfAttributes["status"] ?? "已完成", ICFColors.icfMuted, 4)
                        }
                        .padding(8)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        HStack(spacing: 10) {
                            Button("再来一张") {
                                Task {
                                    if await icfEnv.icfRequirePhotoAccess() { icfIsPicking = true }
                                }
                            }
                            .buttonStyle(ICFCapsuleButtonStyle(icfBackground: .white, icfForeground: Color(icfHex: 0x8B93AA), icfBorder: Color.black.opacity(0.06)))
                            Button("保存到相册") {
                                Task { await icfSave(icfImage) }
                            }
                            .buttonStyle(ICFCapsuleButtonStyle(icfBackground: Color(icfHex: 0x1A1A1A), icfForeground: .white))
                            .disabled(icfRecord.icfAttributes["status"] != "已完成")
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 20)
                }
            }
        }
        .navigationTitle("绘画结果")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    icfShowDelete = true
                } label: {
                    Image(systemName: "trash")
                }
            }
        }
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbarBackground(ICFColors.icfParameterBackground, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .alert("您确定要删除这条绘画记录吗？", isPresented: $icfShowDelete) {
            Button("取消", role: .cancel) {}
            Button("确定", role: .destructive) { icfDelete() }
        }
        .sheet(isPresented: $icfShowReport) {
            if let icfRecord {
                NavigationStack {
                    ICFReportPage(icfRecord: icfRecord) {
                        icfShowReport = false
                        NotificationCenter.default.post(name: .icfDrawingRecordsChanged, object: nil)
                    }
                    .environmentObject(icfEnv)
                }
            }
        }
        .icfPhotoPicker(icfIsPresented: $icfIsPicking) { icfImages in
            if let icfFirst = icfImages.first {
                icfNewImage = icfFirst
                icfShowNewParams = true
            }
        }
        .navigationDestination(isPresented: $icfShowNewParams) {
            if let icfNewImage, let icfRecord {
                ICFAIDrawParamPage(
                    icfSourceImage: icfNewImage,
                    icfPrefillStyleID: icfRecord.icfAttributes["styleID"],
                    icfPrefillSize: icfRecord.icfAttributes["size"]
                )
                .environmentObject(icfEnv)
            }
        }
    }

    private func icfInfoRow(_ icfTitle: String, _ icfValue: String, _ icfColor: Color, _ icfRadius: CGFloat) -> some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: icfRadius)
                .fill(icfColor)
                .frame(width: 10, height: 10)
            Text(icfTitle)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.black.opacity(0.7))
            Spacer()
            Text(icfValue)
                .font(.system(size: 13))
                .foregroundStyle(Color.black.opacity(0.5))
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .frame(height: 48)
    }

    private func icfDelete() {
        guard let icfRecord else { return }
        Task {
            do {
                icfEnv.icfDeleteDrawingImage(icfRecord)
                _ = try await icfEnv.icfDeleteRecord(icfRecord.id)
                icfEnv.icfShowToast("删除完成")
                NotificationCenter.default.post(name: .icfDrawingRecordsChanged, object: nil)
                icfDismiss()
            } catch {
                icfEnv.icfShowToast(error.localizedDescription, icfIsError: true)
            }
        }
    }

    private func icfSave(_ icfImage: UIImage?) async {
        guard let icfImage else {
            icfEnv.icfShowToast("图片不存在", icfIsError: true)
            return
        }
        guard icfEnv.icfCheckMembershipGate() else { return }
        icfIsSaving = true
        defer { icfIsSaving = false }
        do {
            try await icfEnv.icfSaveImageToPhotoLibrary(icfImage)
            icfEnv.icfShowToast("保存成功")
        } catch {
            icfEnv.icfShowToast("保存失败，请稍后重试", icfIsError: true)
        }
    }
}

struct ICFReportPage: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss
    let icfRecord: ICFRecord
    var icfOnSubmitted: () -> Void

    private let icfTypes = ["风格不符", "画面模糊", "内容不适", "其他问题"]
    @State private var icfSelectedType: String?
    @State private var icfContent = ""
    @State private var icfIsSubmitting = false

    var body: some View {
        VStack(spacing: 0) {
            List {
                ForEach(icfTypes, id: \.self) { icfType in
                    Button {
                        icfSelectedType = icfType
                    } label: {
                        HStack {
                            Text(icfType)
                                .foregroundStyle(.black)
                            Spacer()
                            Image(systemName: icfSelectedType == icfType ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(icfSelectedType == icfType ? ICFColors.icfOrange : Color.gray.opacity(0.4))
                        }
                    }
                }
                Section {
                    TextEditor(text: $icfContent)
                        .frame(minHeight: 120)
                        .overlay(alignment: .topLeading) {
                            if icfContent.isEmpty {
                                Text("请填写反馈内容")
                                    .font(.system(size: 13))
                                    .foregroundStyle(.gray.opacity(0.6))
                                    .padding(.top, 8)
                                    .padding(.leading, 5)
                                    .allowsHitTesting(false)
                            }
                        }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.white)
        }
        .background(Color.white.ignoresSafeArea())
        .navigationTitle("反馈举报")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("提交") { icfSubmit() }
                    .disabled(icfIsSubmitting)
            }
        }
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbarBackground(.white, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }

    private func icfSubmit() {
        guard let icfSelectedType else {
            icfEnv.icfShowToast("请选择举报类型")
            return
        }
        guard !icfContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            icfEnv.icfShowToast("请填写反馈内容")
            return
        }
        icfIsSubmitting = true
        Task {
            do {
                let icfReportText = "作品举报｜作品标识：\(icfRecord.id.uuidString)｜类型：\(icfSelectedType)｜内容：\(icfContent)"
                try await icfEnv.icfFeedback.icfSendFeedback(icfContent: icfReportText, icfContact: "举报处理")
                var icfUpdated = icfRecord
                icfUpdated.icfAttributes["reportedAt"] = ISO8601DateFormatter().string(from: Date())
                icfUpdated.icfAttributes["reportType"] = icfSelectedType
                icfUpdated.icfAttributes["reportContent"] = icfContent
                _ = try await icfEnv.icfSaveRecord(icfUpdated)
                icfEnv.icfShowToast("提交成功")
                icfOnSubmitted()
                icfDismiss()
            } catch {
                icfEnv.icfShowToast(error.localizedDescription, icfIsError: true)
            }
            icfIsSubmitting = false
        }
    }
}

extension Date {
    var icfDateText: String {
        let icfFormatter = DateFormatter()
        icfFormatter.dateFormat = "yyyy-MM-dd HH:mm"
        return icfFormatter.string(from: self)
    }
}
