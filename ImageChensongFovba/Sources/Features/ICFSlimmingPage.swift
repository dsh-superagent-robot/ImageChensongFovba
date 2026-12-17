// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI

struct ICFSlimmingPage: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Environment(\.dismiss) private var icfDismiss

    @State private var icfImage: UIImage?
    @State private var icfStrength: Double = 0
    @State private var icfPreview: UIImage?
    @State private var icfIsPicking = false
    @State private var icfIsSaving = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    icfDismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                }
                Spacer()
                Text("瘦身")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
            ZStack {
                Color(icfHex: 0x2A2A2A)
                if let icfShown = icfPreview ?? icfImage {
                    Image(uiImage: icfShown)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .padding(12)
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "figure.arms.open")
                            .font(.system(size: 44, weight: .ultraLight))
                            .foregroundStyle(.white.opacity(0.3))
                        Button("选择照片") {
                            Task {
                                if await icfEnv.icfRequirePhotoAccess() { icfIsPicking = true }
                            }
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ICFColors.icfOrange)
                    }
                }
            }
            .frame(maxHeight: .infinity)
            VStack(spacing: 10) {
                HStack {
                    Text("瘦身强度")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.6))
                    Slider(value: $icfStrength, in: 0...100)
                        .tint(ICFColors.icfOrange)
                        .onChange(of: icfStrength) { _ in icfUpdatePreview() }
                    Text("\(Int(icfStrength))")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 26)
                }
                .padding(.horizontal, 16)
                HStack(spacing: 12) {
                    Button("重新选择") {
                        Task {
                            if await icfEnv.icfRequirePhotoAccess() { icfIsPicking = true }
                        }
                    }
                    .buttonStyle(ICFCapsuleButtonStyle(icfBackground: Color.white.opacity(0.12), icfForeground: .white, icfBorder: Color.white.opacity(0.2)))
                    Button("保存") {
                        Task { await icfSave() }
                    }
                    .buttonStyle(ICFCapsuleButtonStyle(icfBackground: ICFColors.icfOrange, icfForeground: .black))
                    .disabled(icfImage == nil || icfIsSaving)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
            .padding(.top, 10)
        }
        .background(ICFColors.icfInk.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .icfPhotoPicker(icfIsPresented: $icfIsPicking) { icfImages in
            if let icfFirst = icfImages.first {
                icfImage = icfFirst
                icfUpdatePreview()
            }
        }
        .onDisappear {
            icfEnv.icfHidesTabBar = false
        }
        .onAppear {
            icfEnv.icfHidesTabBar = true
            guard icfImage == nil else { return }
            Task {
                try? await Task.sleep(nanoseconds: 300_000_000)
                if await icfEnv.icfRequirePhotoAccess() {
                    icfIsPicking = true
                }
            }
        }
    }

    private func icfUpdatePreview() {
        guard let icfImage else { return }
        let icfSmall = ICFImageTool.icfResized(icfImage, icfMaxDimension: 1200)
        icfPreview = ICFImageEngine.icfSlim(icfSmall, icfStrength: icfStrength)
    }

    private func icfSave() async {
        guard let icfImage else { return }
        guard icfEnv.icfCheckMembershipGate() else { return }
        icfIsSaving = true
        defer { icfIsSaving = false }
        let icfRendered = ICFImageEngine.icfSlim(icfImage, icfStrength: icfStrength)
        do {
            try await icfEnv.icfSaveImageToPhotoLibrary(icfRendered)
            icfEnv.icfShowToast("保存成功")
        } catch {
            icfEnv.icfShowToast(error.localizedDescription, icfIsError: true)
        }
    }
}
