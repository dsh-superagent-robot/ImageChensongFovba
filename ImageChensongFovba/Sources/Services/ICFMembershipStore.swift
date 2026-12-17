// Architecture: MVIStateMachine
// Layer: Application
import Foundation
import StoreKit

struct ICFSubscriptionPlan: Identifiable, Equatable, Sendable {
    let id: String
    let icfTitle: String
    let icfSubtitle: String
    let icfPrice: String
    let icfPeriod: String
    let icfIsRecommended: Bool
}

@MainActor
final class ICFMembershipStore: ObservableObject {
    @Published private(set) var icfIsVIP: Bool
    @Published private(set) var icfPlans: [ICFSubscriptionPlan]
    @Published private(set) var icfProducts: [Product] = []
    @Published var icfWorking = false
    @Published var icfMessage: String?

    /// The activity membership switch normally comes from the startup configuration service.
    /// No configuration endpoint is specified for this project, so the documented "off means
    /// everyone passes" branch is the default. The paywall is still reachable from Mine and
    /// onboarding, and every gated operation checks this value at call time.
    @Published var icfActivityGateEnabled: Bool
    @Published var icfScreenshotProtection: Bool

    private let icfDefaults: UserDefaults
    private static let icfVIPKey = "icf.membership.vip"
    private static let icfGateKey = "icf.membership.activity.gate"

    init(icfDefaults: UserDefaults = .standard) {
        self.icfDefaults = icfDefaults
        icfIsVIP = icfDefaults.bool(forKey: Self.icfVIPKey)
        icfActivityGateEnabled = icfDefaults.bool(forKey: Self.icfGateKey)
        icfScreenshotProtection = false
        icfPlans = [
            ICFSubscriptionPlan(
                id: ICFConfiguration.icfWeeklyProductID,
                icfTitle: "周会员",
                icfSubtitle: "3天免费试用 · 随时取消",
                icfPrice: "¥7.99",
                icfPeriod: "每周",
                icfIsRecommended: false
            ),
            ICFSubscriptionPlan(
                id: ICFConfiguration.icfYearlyProductID,
                icfTitle: "年会员",
                icfSubtitle: "限时特惠 · 立省 80%",
                icfPrice: "¥39.99",
                icfPeriod: "每年",
                icfIsRecommended: true
            )
        ]
    }

    func icfRefreshEntitlement() async {
        var icfEntitled = false
        for await icfResult in Transaction.currentEntitlements {
            if case .verified(let icfTransaction) = icfResult,
               ICFConfiguration.icfProductIDs.contains(icfTransaction.productID),
               icfTransaction.revocationDate == nil {
                icfEntitled = true
            }
        }
        icfApplyVIP(icfEntitled)
    }

    func icfLoadProducts() async {
        do {
            let icfLoaded = try await Product.products(for: ICFConfiguration.icfProductIDs)
            icfProducts = icfLoaded
            guard !icfLoaded.isEmpty else { return }
            icfPlans = icfPlans.map { icfPlan in
                guard let icfProduct = icfLoaded.first(where: { $0.id == icfPlan.id }) else { return icfPlan }
                return ICFSubscriptionPlan(
                    id: icfPlan.id,
                    icfTitle: icfPlan.icfTitle,
                    icfSubtitle: icfProduct.description.isEmpty ? icfPlan.icfSubtitle : icfProduct.description,
                    icfPrice: icfProduct.displayPrice,
                    icfPeriod: icfPlan.icfPeriod,
                    icfIsRecommended: icfPlan.icfIsRecommended
                )
            }
        } catch {
            // Keep the documented product information as an offline display fallback.
        }
    }

    func icfPurchase(icfPlanID: String) async -> Bool {
        guard !icfWorking else { return false }
        icfWorking = true
        defer { icfWorking = false }
        guard AppStore.canMakePayments else {
            icfMessage = "尚未开启应用内付费购买"
            return false
        }
        do {
            var icfProducts = self.icfProducts
            if icfProducts.isEmpty {
                icfProducts = try await Product.products(for: ICFConfiguration.icfProductIDs)
                self.icfProducts = icfProducts
            }
            guard let icfProduct = icfProducts.first(where: { $0.id == icfPlanID }) else {
                icfMessage = "无效商品"
                return false
            }
            let icfResult = try await icfProduct.purchase()
            switch icfResult {
            case .success(let icfVerification):
                switch icfVerification {
                case .verified(let icfTransaction):
                    await icfTransaction.finish()
                    icfApplyVIP(true)
                    icfMessage = "交易成功"
                    NotificationCenter.default.post(name: .icfMembershipChanged, object: nil)
                    return true
                case .unverified:
                    icfMessage = "交易失败"
                    return false
                }
            case .userCancelled:
                icfMessage = "您取消了支付"
                return false
            case .pending:
                icfMessage = "交易处理中，请稍后确认"
                return false
            @unknown default:
                icfMessage = "交易失败"
                return false
            }
        } catch {
            icfMessage = "操作失败"
            return false
        }
    }

    func icfRestore() async -> Bool {
        guard !icfWorking else { return false }
        icfWorking = true
        defer { icfWorking = false }
        icfMessage = "恢复购买中"
        do {
            try await AppStore.sync()
        } catch {
            icfMessage = "购买服务中断了，请点击「恢复购买」试试"
            return false
        }
        await icfRefreshEntitlement()
        if icfIsVIP {
            icfMessage = "恢复成功"
            NotificationCenter.default.post(name: .icfMembershipChanged, object: nil)
            return true
        }
        icfMessage = "无订阅记录，现在去订阅"
        return false
    }

    private func icfApplyVIP(_ icfValue: Bool) {
        icfIsVIP = icfValue
        icfDefaults.set(icfValue, forKey: Self.icfVIPKey)
    }

    func icfSetActivityGate(_ icfEnabled: Bool) {
        icfActivityGateEnabled = icfEnabled
        icfDefaults.set(icfEnabled, forKey: Self.icfGateKey)
    }

    var icfWeeklyPlan: ICFSubscriptionPlan {
        icfPlans.first(where: { $0.id == ICFConfiguration.icfWeeklyProductID }) ?? icfPlans[0]
    }
}
