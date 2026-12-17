// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI

enum ICFLegalKind: String, Identifiable {
    case icfPrivacy
    case icfTerms
    case icfMembership

    var id: String { rawValue }

    var icfTitle: String {
        switch self {
        case .icfPrivacy: "隐私协议"
        case .icfTerms: "服务条款"
        case .icfMembership: "会员服务协议"
        }
    }

    var icfBody: String {
        switch self {
        case .icfPrivacy:
            """
            隐私协议

            我们重视你的隐私。本应用仅在你授权后访问相机、相册、麦克风与位置能力，用于拍摄、修图、保存作品与在照片中记录拍摄地点。

            相机与相册内容只在本机处理；当你主动使用 AI 绘画、漫画生成或意见反馈时，所选择的图片或填写的文字会传输到对应服务以完成你请求的功能。

            你可以随时在系统“设置”中关闭相机、相册、麦克风或定位权限。关闭后，相关功能将不可用，但不会影响其他本地功能。

            我们不会出售你的个人信息。意见反馈中的联系方式仅用于回复你提交的问题。

            隐私政策在线地址：\(ICFConfiguration.icfPrivacyURL)
            """
        case .icfTerms:
            """
            服务条款

            欢迎使用胶片感CCD。使用本应用即表示你同意遵守本条款及适用的法律法规。

            你应对使用本应用拍摄、导入、编辑和发布的图片与视频拥有合法权利，不得利用本应用制作、传播违法违规内容。

            应用内的 AI 生成能力由第三方服务提供。生成结果仅供个人创作参考，你应在发布前自行确认内容合法、真实且不侵犯他人权益。

            订阅、恢复购买与自动续费由 App Store 处理。你可以在系统订阅管理中查看、管理或取消订阅。

            我们会持续改进产品，并可能更新本条款。更新后的条款将在应用内展示。
            """
        case .icfMembership:
            """
            会员服务协议

            会员为自动续期订阅服务，包含周会员与年会员两种周期，具体价格以购买页和 App Store 展示为准。

            付款将在你确认购买后从 Apple 账户扣款。订阅会在当前周期结束前自动续订，除非你在当前周期结束至少 24 小时前取消。

            你可以在“设置 - Apple 账户 - 订阅”中管理或取消订阅。取消后，已支付的当前周期权益仍可使用至周期结束。

            如遇购买丢失，可使用购买页的“恢复购买”恢复权益。若服务端校验未通过，我们将按页面提示处理。

            会员权益仅限本应用内使用，不得转让、出租或用于商业转售。
            """
        }
    }
}

struct ICFLegalView: View {
    let icfKind: ICFLegalKind
    @Environment(\.dismiss) private var icfDismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(icfKind.icfTitle)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(ICFColors.icfInk)
                Text(icfKind.icfBody)
                    .font(.system(size: 15))
                    .lineSpacing(6)
                    .foregroundStyle(Color.black.opacity(0.78))
                if icfKind == .icfPrivacy, let icfURL = URL(string: ICFConfiguration.icfPrivacyURL) {
                    Link("查看在线隐私政策", destination: icfURL)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ICFColors.icfOrange)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.white.ignoresSafeArea())
        .navigationTitle(icfKind.icfTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    icfDismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.black)
                }
            }
        }
        .icfNavigationChrome()
    }
}
