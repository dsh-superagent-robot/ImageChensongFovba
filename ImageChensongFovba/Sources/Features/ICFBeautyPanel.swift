// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI

struct ICFBeautyPanel: View {
    @EnvironmentObject private var icfEnv: ICFAppEnvironment
    @Binding var icfState: ICFBeautyState
    var icfOnClose: () -> Void
    var icfOnCompare: ((Bool) -> Void)? = nil

    @State private var icfHistory: [ICFBeautyState] = []
    @State private var icfHistoryIndex = -1
    @State private var icfIsComparing = false

    private var icfCategory: ICFBeautyCategory {
        ICFBeautyCategory(rawValue: icfState.icfCategory) ?? .icfPreset
    }

    private var icfEffects: [ICFBeautyEffect] {
        ICFBeautyCatalog.icfEffects(for: icfCategory)
    }

    private var icfActiveEffect: ICFBeautyEffect? {
        if let icfID = icfState.icfActiveEffectID {
            return icfEffects.first(where: { $0.id == icfID })
        }
        if icfCategory == .icfPreset {
            return icfEffects.first(where: { $0.id == icfState.icfPresetID })
        }
        if icfCategory == .icfFilter {
            return icfEffects.first(where: { $0.id == icfState.icfFilterID })
        }
        if icfCategory == .icfSticker {
            return icfEffects.first(where: { $0.id == icfState.icfStickerID })
        }
        return nil
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(0.32)
                .ignoresSafeArea()
                .onTapGesture { icfOnClose() }
            VStack(spacing: 0) {
                HStack {
                    Text("美颜")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                    Spacer()
                    Button {
                        icfOnClose()
                    } label: {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                    }
                }
                .padding(.horizontal, 16)
                .frame(height: 44)

                HStack(alignment: .top, spacing: 0) {
                    VStack(spacing: 0) {
                        ForEach(ICFBeautyCategory.allCases) { icfItem in
                            Button {
                                icfSelectCategory(icfItem)
                            } label: {
                                VStack(spacing: 3) {
                                    Text(icfItem.icfTitle)
                                        .font(.system(size: 12, weight: icfCategory == icfItem ? .semibold : .regular))
                                        .foregroundStyle(icfCategory == icfItem ? .white : Color.white.opacity(0.3))
                                    if icfCategory == icfItem {
                                        Circle().fill(.white).frame(width: 3, height: 3)
                                    }
                                }
                                .frame(width: 72, height: 52)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                    }
                    .frame(width: 72)

                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHGrid(rows: [GridItem(.fixed(78), spacing: icfCategory.rawValue <= 2 ? 6 : 10)], spacing: icfCategory.rawValue <= 2 ? 2 : 10) {
                            ForEach(icfEffects) { icfEffect in
                                icfEffectCell(icfEffect)
                            }
                        }
                        .padding(.horizontal, 6)
                    }
                    .frame(height: 176)
                }

                if icfCategory.icfHasSlider {
                    icfSliderLayer
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                Spacer(minLength: 0)
            }
            .frame(height: 400)
            .background(
                Color(icfHex: 0x1E1D1C)
                    .ignoresSafeArea(edges: .bottom)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .padding(.bottom, 0)
        }
        .onAppear {
            if icfHistory.isEmpty {
                icfHistory = [icfState]
                icfHistoryIndex = 0
            }
        }
    }

    private func icfEffectCell(_ icfEffect: ICFBeautyEffect) -> some View {
        let icfSelected = icfIsSelected(icfEffect)
        return Button {
            icfApplyEffect(icfEffect)
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: icfEffect.icfColors.map { Color(icfHex: $0) },
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    if icfEffect.icfIsSticker && icfEffect.id != "sticker_original" {
                        Text(icfEffect.icfName)
                            .font(.system(size: 30))
                    } else {
                        Image(systemName: icfEffect.icfSymbol)
                            .font(.system(size: 21, weight: .light))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    if icfSelected {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.white.opacity(0.22))
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(ICFColors.icfOrange, lineWidth: 2)
                    }
                }
                .frame(width: 60, height: 60)
                Text(icfEffect.icfIsSticker && icfEffect.id != "sticker_original" ? "贴纸" : icfEffect.icfName)
                    .font(.system(size: 10, weight: icfSelected ? .semibold : .regular))
                    .foregroundStyle(icfSelected ? ICFColors.icfOrange : Color.white.opacity(0.7))
                    .lineLimit(1)
            }
            .frame(width: 66)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var icfSliderLayer: some View {
        HStack(spacing: 8) {
            Button {
                icfUndo()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(icfHistoryIndex > 0 ? .white : Color.white.opacity(0.2))
                    .frame(width: 30, height: 34)
            }
            .disabled(icfHistoryIndex <= 0)

            Text("\(Int(icfSliderValue))")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.white.opacity(0.6))
                .frame(width: 26)
            Slider(
                value: Binding(
                    get: { icfSliderValue },
                    set: { icfNewValue in
                        icfState.icfSetSlider(icfNewValue)
                        icfPushHistory()
                    }
                ),
                in: icfSliderRange,
                step: 1
            )
            .tint(ICFColors.icfOrange)
            if let icfEffect = icfActiveEffect, icfEffect.icfBidirectional {
                Text("双向")
                    .font(.system(size: 8))
                    .foregroundStyle(.white.opacity(0.4))
            }
            Button {
                icfRedo()
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(icfHistoryIndex < icfHistory.count - 1 ? .white : Color.white.opacity(0.2))
                    .frame(width: 30, height: 34)
            }
            .disabled(icfHistoryIndex >= icfHistory.count - 1)
            Button {
                icfIsComparing = true
                icfOnCompare?(true)
            } label: {
                Text("对比")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .frame(height: 28)
                    .background(Color.white.opacity(0.12))
                    .clipShape(Capsule())
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onEnded { _ in
                        icfIsComparing = false
                        icfOnCompare?(false)
                    }
            )
        }
        .padding(.horizontal, 10)
        .frame(height: 44)
        .background(Color(red: 0.165, green: 0.165, blue: 0.165).opacity(0.8))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 10)
    }

    private var icfSliderRange: ClosedRange<Double> {
        if let icfEffect = icfActiveEffect, icfEffect.icfBidirectional {
            return -50...50
        }
        return 0...100
    }

    private var icfSliderValue: Double {
        let icfRaw = icfState.icfSliderValue()
        if let icfEffect = icfActiveEffect, icfEffect.icfBidirectional {
            return max(-50, min(50, icfRaw))
        }
        return max(0, min(100, icfRaw))
    }

    private func icfIsSelected(_ icfEffect: ICFBeautyEffect) -> Bool {
        switch icfCategory {
        case .icfPreset: return icfState.icfPresetID == icfEffect.id
        case .icfFilter: return icfState.icfFilterID == icfEffect.id
        case .icfSticker: return icfState.icfStickerID == icfEffect.id
        case .icfSkin, .icfFace: return icfState.icfActiveEffectID == icfEffect.id
        }
    }

    private func icfSelectCategory(_ icfNewCategory: ICFBeautyCategory) {
        if icfState.icfPresetID != "preset_original" && icfNewCategory != .icfPreset && icfNewCategory != .icfSticker {
            icfState.icfPresetID = "preset_original"
            icfEnv.icfShowToast("一键美颜已关闭")
        }
        icfState.icfCategory = icfNewCategory.rawValue
        if icfNewCategory == .icfSkin, icfState.icfActiveEffectID == nil {
            icfState.icfActiveEffectID = "skin_smooth"
        }
        if icfNewCategory == .icfFace, icfState.icfActiveEffectID == nil {
            icfState.icfActiveEffectID = "face_eye"
        }
        if icfNewCategory == .icfFilter, icfState.icfActiveEffectID == nil {
            icfState.icfActiveEffectID = icfState.icfFilterID
        }
        if !icfNewCategory.icfHasSlider {
            icfState.icfActiveEffectID = nil
        }
        icfPushHistory()
    }

    private func icfApplyEffect(_ icfEffect: ICFBeautyEffect) {
        icfState.icfSelect(icfEffect: icfEffect, icfCategory: icfCategory)
        icfPushHistory()
    }

    private func icfPushHistory() {
        guard icfHistory.last != icfState else { return }
        if icfHistoryIndex < icfHistory.count - 1 {
            icfHistory = Array(icfHistory.prefix(icfHistoryIndex + 1))
        }
        icfHistory.append(icfState)
        if icfHistory.count > 19 {
            icfHistory.removeFirst(icfHistory.count - 19)
        }
        icfHistoryIndex = icfHistory.count - 1
    }

    private func icfUndo() {
        guard icfHistoryIndex > 0 else { return }
        icfHistoryIndex -= 1
        icfState = icfHistory[icfHistoryIndex]
    }

    private func icfRedo() {
        guard icfHistoryIndex < icfHistory.count - 1 else { return }
        icfHistoryIndex += 1
        icfState = icfHistory[icfHistoryIndex]
    }
}
