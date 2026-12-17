// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI
import UIKit

struct ICFAdjustPanel: View {
    @Binding var icfValues: ICFAdjustmentValues
    @Binding var icfSelection: Int
    @Binding var icfHistory: [ICFAdjustAction]
    @Binding var icfHistoryIndex: Int

    private var icfValue: Double {
        switch icfSelection {
        case 0: icfValues.icfBrightness
        case 1: icfValues.icfContrast
        case 2: icfValues.icfSaturation
        case 3: icfValues.icfExposure
        case 4: icfValues.icfSharpen
        case 5: icfValues.icfHue
        case 6: icfValues.icfShadows
        case 7: icfValues.icfVibrance
        default: 0
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 0) {
                    ForEach(0..<8, id: \.self) { icfIndex in
                        Button {
                            icfSelection = icfIndex
                        } label: {
                            Text(ICFAdjustDefinition.icfTitles[icfIndex])
                                .font(.system(size: 12, weight: icfSelection == icfIndex ? .semibold : .regular))
                                .foregroundStyle(icfSelection == icfIndex ? ICFColors.icfOrange : .white.opacity(0.65))
                                .frame(width: 64, height: 40)
                                .background(icfSelection == icfIndex ? Color.white.opacity(0.08) : Color.clear)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            if icfSelection >= 0 && icfSelection < 8 {
                VStack(spacing: 4) {
                    HStack {
                        Text(ICFAdjustDefinition.icfTitles[icfSelection])
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.white.opacity(0.65))
                        Spacer()
                        Text(String(format: "%.2f", icfValue))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 14)
                    Slider(
                        value: Binding(
                            get: { icfValue },
                            set: { icfNewValue in
                                icfSetValue(icfNewValue)
                            }
                        ),
                        in: ICFAdjustDefinition.icfRanges[icfSelection]
                    )
                    .tint(ICFColors.icfOrange)
                    .padding(.horizontal, 14)
                    .onChange(of: icfSelection) { _ in }
                }
                HStack(spacing: 18) {
                    Button {
                        icfStep(-1)
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(icfHistoryIndex > 0 ? .white : .white.opacity(0.25))
                    }
                    .disabled(icfHistoryIndex <= 0)
                    Button {
                        icfStep(1)
                    } label: {
                        Image(systemName: "arrow.uturn.forward")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(icfHistoryIndex < icfHistory.count - 1 ? .white : .white.opacity(0.25))
                    }
                    .disabled(icfHistoryIndex >= icfHistory.count - 1)
                    Text("调整历史")
                        .font(.system(size: 9))
                        .foregroundStyle(.white.opacity(0.4))
                }
            } else {
                Text("选择一个调整项")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.45))
                    .frame(height: 80)
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 6)
    }

    private func icfSetValue(_ icfNewValue: Double) {
        let icfAction = ICFAdjustAction(icfIndex: icfSelection, icfValue: icfNewValue)
        if icfHistoryIndex < icfHistory.count - 1 {
            icfHistory = Array(icfHistory.prefix(icfHistoryIndex + 1))
        }
        if icfHistory.last?.icfIndex != icfAction.icfIndex || abs((icfHistory.last?.icfValue ?? -999) - icfAction.icfValue) > 0.0001 {
            icfHistory.append(icfAction)
            if icfHistory.count > 19 { icfHistory.removeFirst(icfHistory.count - 19) }
        }
        icfHistoryIndex = icfHistory.count - 1
        switch icfSelection {
        case 0: icfValues.icfBrightness = icfNewValue
        case 1: icfValues.icfContrast = icfNewValue
        case 2: icfValues.icfSaturation = icfNewValue
        case 3: icfValues.icfExposure = icfNewValue
        case 4: icfValues.icfSharpen = icfNewValue
        case 5: icfValues.icfHue = icfNewValue
        case 6: icfValues.icfShadows = icfNewValue
        case 7: icfValues.icfVibrance = icfNewValue
        default: break
        }
    }

    private func icfStep(_ icfDirection: Int) {
        let icfNextIndex = icfHistoryIndex + icfDirection
        guard icfNextIndex >= 0, icfNextIndex < icfHistory.count else { return }
        icfHistoryIndex = icfNextIndex
        let icfAction = icfHistory[icfNextIndex]
        icfSelection = icfAction.icfIndex
        icfSetValue(icfAction.icfValue)
    }
}

struct ICFBackgroundPanel: View {
    @Binding var icfState: ICFBackgroundState
    @State private var icfShowColorPicker = false

    private let icfModeTitles = ["纯色", "模糊", "取色管"]

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 10) {
                Text("比例")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(0..<ICFImageEngine.icfBackgroundRatios.count, id: \.self) { icfIndex in
                            Button {
                                icfState.icfRatioIndex = icfIndex
                                icfState.icfIsApplied = true
                            } label: {
                                Text(ICFImageEngine.icfBackgroundRatios[icfIndex].0)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(icfState.icfRatioIndex == icfIndex ? .black : .white)
                                    .padding(.horizontal, 10)
                                    .frame(height: 30)
                                    .background(icfState.icfRatioIndex == icfIndex ? Color.white : Color.white.opacity(0.08))
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Text("颜色")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                HStack(spacing: 7) {
                    ForEach(0..<3, id: \.self) { icfMode in
                        Button {
                            icfState.icfMode = icfMode
                            icfState.icfIsApplied = true
                        } label: {
                            Text(icfModeTitles[icfMode])
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(icfState.icfMode == icfMode ? .black : .white)
                                .padding(.horizontal, 9)
                                .frame(height: 28)
                                .background(icfState.icfMode == icfMode ? Color.white : Color.white.opacity(0.08))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                    if icfState.icfMode == 2 {
                        ColorPicker("", selection: Binding(
                            get: { Color(uiColor: icfState.icfColor) },
                            set: { icfState.icfColor = UIColor($0); icfState.icfIsApplied = true }
                        ))
                        .labelsHidden()
                    }
                }
                HStack(spacing: 8) {
                    ForEach(0..<ICFImageEngine.icfBackgroundColors.count, id: \.self) { icfIndex in
                        Button {
                            icfState.icfColorIndex = icfIndex
                            icfState.icfColor = ICFImageEngine.icfBackgroundColors[icfIndex]
                            icfState.icfIsApplied = true
                        } label: {
                            Circle()
                                .fill(Color(uiColor: ICFImageEngine.icfBackgroundColors[icfIndex]))
                                .frame(width: 30, height: 30)
                                .overlay {
                                    Circle().stroke(icfState.icfColorIndex == icfIndex ? ICFColors.icfOrange : Color.white.opacity(0.3), lineWidth: 2)
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
                HStack {
                    Text("缩放")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.55))
                    Slider(value: Binding(
                        get: { Double(icfState.icfScale) },
                        set: { icfState.icfScale = CGFloat($0); icfState.icfIsApplied = true }
                    ), in: 0.4...2.0)
                    .tint(ICFColors.icfOrange)
                }
                HStack {
                    Text("旋转")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.55))
                    Slider(value: Binding(
                        get: { icfState.icfRotation },
                        set: { icfState.icfRotation = $0; icfState.icfIsApplied = true }
                    ), in: -180...180)
                    .tint(ICFColors.icfOrange)
                    Toggle("", isOn: Binding(
                        get: { icfState.icfMirror },
                        set: { icfState.icfMirror = $0; icfState.icfIsApplied = true }
                    ))
                    .labelsHidden()
                    .tint(ICFColors.icfOrange)
                    .scaleEffect(0.7)
                }
                HStack(spacing: 10) {
                    Button("关闭背景") {
                        icfState.icfIsApplied = false
                    }
                    .font(.system(size: 11))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                    .background(Color.white.opacity(0.1))
                    .clipShape(Capsule())
                    Button("应用背景") {
                        icfState.icfIsApplied = true
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                    .background(ICFColors.icfOrange)
                    .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
    }
}
