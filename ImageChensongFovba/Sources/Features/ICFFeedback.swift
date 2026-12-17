// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI

struct ICFFeedbackListView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @State private var icfThreads: [ICFFeedbackThread] = []
    @State private var icfIsLoading = false
    @State private var icfError: String?
    @State private var icfShowCompose = false
    @State private var icfRefreshToken = UUID()

    var body: some View {
        ZStack {
            Color(icfHex: 0xF6F5FA).ignoresSafeArea()
            if icfIsLoading && icfThreads.isEmpty {
                ProgressView("正在加载").tint(ICFColors.icfOrange)
            } else if icfThreads.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "bubble.left.and.bubble.right")
                        .font(.system(size: 42, weight: .ultraLight))
                        .foregroundStyle(Color.black.opacity(0.2))
                    Text("暂无反馈")
                        .font(.system(size: 14))
                        .foregroundStyle(ICFColors.icfMuted)
                    if let icfError {
                        Text(icfError)
                            .font(.system(size: 11))
                            .foregroundStyle(ICFColors.icfDanger)
                            .multilineTextAlignment(.center)
                        Button("重试") { Task { await icfLoad() } }
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ICFColors.icfOrange)
                    }
                }
                .padding(.horizontal, 30)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(icfThreads) { icfThread in
                            NavigationLink {
                                ICFFeedbackDetailView(icfThread: icfThread)
                            } label: {
                                HStack(alignment: .top, spacing: 10) {
                                    VStack(alignment: .leading, spacing: 5) {
                                        Text(icfThread.icfContent)
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundStyle(Color.black.opacity(0.78))
                                            .lineLimit(2)
                                        Text(icfThread.icfReply.isEmpty ? "暂无回复" : icfThread.icfReply)
                                            .font(.system(size: 11))
                                            .foregroundStyle(icfThread.icfReply.isEmpty ? Color.gray.opacity(0.5) : ICFColors.icfMuted)
                                            .lineLimit(1)
                                        Text(icfThread.icfCreatedAt.icfDateText)
                                            .font(.system(size: 10))
                                            .foregroundStyle(ICFColors.icfPale)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(Color.black.opacity(0.18))
                                        .padding(.top, 3)
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                .background(Color.white)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            Divider().background(Color.black.opacity(0.04))
                        }
                    }
                    .padding(.top, 8)
                }
                .refreshable { await icfLoad() }
            }
        }
        .navigationTitle("意见反馈")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("去反馈") { icfShowCompose = true }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(ICFColors.icfOrange)
            }
        }
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbarBackground(Color.white, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .task { await icfLoad() }
        .onChange(of: icfRefreshToken) { _ in
            Task { await icfLoad() }
        }
        .navigationDestination(isPresented: $icfShowCompose) {
            ICFFeedbackComposeView {
                icfRefreshToken = UUID()
            }
        }
    }

    private func icfLoad() async {
        guard !icfIsLoading else { return }
        icfIsLoading = true
        icfError = nil
        do {
            let icfMessages = try await icfEnv.icfFeedback.icfFetchHistory()
            icfThreads = ICFFeedbackService.icfThreads(from: icfMessages)
            if let icfUnread = try? await icfEnv.icfFeedback.icfUnreadCount() {
                icfEnv.icfUnreadFeedback = icfUnread
            }
        } catch {
            icfError = error.localizedDescription
            if icfThreads.isEmpty {
                icfEnv.icfShowToast(error.localizedDescription, icfIsError: true)
            }
        }
        icfIsLoading = false
    }
}

struct ICFFeedbackDetailView: View {
    let icfThread: ICFFeedbackThread

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("反馈内容")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.85))
                Text(icfThread.icfContent)
                    .font(.system(size: 14, weight: .medium))
                    .lineSpacing(3)
                    .foregroundStyle(Color.black.opacity(0.75))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Color(icfHex: 0xF6F5FA))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                if !icfThread.icfImages.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(icfThread.icfImages, id: \.self) { icfURL in
                                ICFRemoteImage(icfUrl: icfURL)
                                    .frame(width: 100, height: 100)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                        }
                    }
                }
                Text("客服回复")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.85))
                    .padding(.top, 4)
                Text(icfThread.icfReply.isEmpty ? "客服将在 24 小时内回复" : icfThread.icfReply)
                    .font(.system(size: 14, weight: .medium))
                    .lineSpacing(3)
                    .foregroundStyle(Color.black.opacity(icfThread.icfReply.isEmpty ? 0.45 : 0.75))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Color(icfHex: 0xF6F5FA))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                Text(icfThread.icfCreatedAt.icfDateText)
                    .font(.system(size: 10))
                    .foregroundStyle(ICFColors.icfPale)
            }
            .padding(16)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(16)
        }
        .background(Color(icfHex: 0xF6F5FA).ignoresSafeArea())
        .navigationTitle("详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbarBackground(Color.white, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }
}

struct ICFFeedbackComposeView: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss
    var icfOnSubmitted: () -> Void

    @State private var icfContent = ""
    @State private var icfContact = ""
    @State private var icfIsSubmitting = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("建议反馈")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.85))
                TextEditor(text: $icfContent)
                    .frame(minHeight: 160)
                    .padding(4)
                    .overlay(alignment: .topLeading) {
                        if icfContent.isEmpty {
                            Text("请输入建议反馈")
                                .font(.system(size: 13))
                                .foregroundStyle(Color.gray.opacity(0.55))
                                .padding(.top, 12)
                                .padding(.leading, 9)
                                .allowsHitTesting(false)
                        }
                    }
                HStack {
                    Spacer()
                    Text("\(icfContent.count)/500")
                        .font(.system(size: 10))
                        .foregroundStyle(ICFColors.icfPale)
                }
                Divider().padding(.vertical, 8)
                Text("联系方式")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.85))
                TextField("请输入联系方式", text: $icfContact)
                    .font(.system(size: 13))
                    .padding(.vertical, 10)
                    .onChange(of: icfContact) { icfValue in
                        if icfValue.count > 50 { icfContact = String(icfValue.prefix(50)) }
                    }
                Divider().padding(.vertical, 8)
                Text("客服将在 24 小时内通过你留下的联系方式回复。")
                    .font(.system(size: 11))
                    .foregroundStyle(ICFColors.icfMuted)
            }
            .padding(16)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(16)
        }
        .background(Color(icfHex: 0xF6F5FA).ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            Button {
                icfSubmit()
            } label: {
                Text(icfIsSubmitting ? "提交中…" : "提交")
            }
            .buttonStyle(ICFPrimaryButtonStyle(icfBackground: ICFColors.icfOrange, icfForeground: .black, icfHeight: 48))
            .disabled(icfIsSubmitting)
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .background(Color(icfHex: 0xF6F5FA).ignoresSafeArea(edges: .bottom))
        }
        .navigationTitle("建议反馈")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbarBackground(Color.white, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }

    private func icfSubmit() {
        guard !icfIsSubmitting else { return }
        let icfTrimmed = icfContent.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !icfTrimmed.isEmpty else {
            icfEnv.icfShowToast("请填写反馈内容")
            return
        }
        let icfContactTrimmed = icfContact.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !icfContactTrimmed.isEmpty else {
            icfEnv.icfShowToast("请输入联系方式")
            return
        }
        icfIsSubmitting = true
        Task {
            do {
                try await icfEnv.icfFeedback.icfSendFeedback(icfContent: icfTrimmed, icfContact: icfContactTrimmed)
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
