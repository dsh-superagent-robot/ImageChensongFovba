// Architecture: MVIStateMachine
// Layer: Application
import Foundation

enum ICFConfiguration {
    static let icfApiHost = "47.237.69.66"
    static let icfGenerateURL = URL(string: "http://\(icfApiHost):8089/huoshan/cvimages/request")!
    static let icfFeedbackBaseURL = "http://\(icfApiHost):8090"
    static let icfOssTokenURL = URL(string: "http://\(icfApiHost):8097/aliyun/security/token")!
    static let icfPrivacyURL = "https://eurachip.net/jiaopianganccd/privacy.html"

    static var icfBundleID: String {
        Bundle.main.bundleIdentifier ?? "com.timelapse.flash.onyx"
    }

    static var icfVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0.0"
    }

    static var icfDeviceIdentifier: String {
        let icfKey = "icf.device.identifier"
        if let icfSaved = UserDefaults.standard.string(forKey: icfKey), !icfSaved.isEmpty {
            return icfSaved
        }
        let icfNew = UUID().uuidString
        UserDefaults.standard.set(icfNew, forKey: icfKey)
        return icfNew
    }

    static let icfWeeklyProductID = "com.timelapse.flash.onyx.week.song"
    static let icfYearlyProductID = "com.timelapse.flash.onyx.year.song"
    static let icfProductIDs = [icfWeeklyProductID, icfYearlyProductID]

    static let icfShareURL = "https://apps.apple.com/app/id\(UserDefaults.standard.string(forKey: "icf.appStoreID") ?? "6844834047")"
}

struct ICFGeneratedPayload: Sendable {
    let icfImageData: Data
    let icfRequestID: String
}

struct ICFNetworkClient: Sendable {
    let icfSession: URLSession

    init(icfSession: URLSession = ICFNetworkClient.icfDefaultSession()) {
        self.icfSession = icfSession
    }

    static func icfDefaultSession() -> URLSession {
        let icfConfiguration = URLSessionConfiguration.default
        icfConfiguration.timeoutIntervalForRequest = 60
        icfConfiguration.timeoutIntervalForResource = 90
        icfConfiguration.waitsForConnectivity = false
        return URLSession(configuration: icfConfiguration)
    }

    func icfData(for icfRequest: URLRequest, icfRetry: Int = 3) async throws -> (Data, HTTPURLResponse) {
        var icfAttempt = 0
        var icfLastError: Error?
        while icfAttempt < icfRetry {
            icfAttempt += 1
            do {
                let (icfData, icfResponse) = try await icfSession.data(for: icfRequest)
                guard let icfHTTP = icfResponse as? HTTPURLResponse else {
                    throw ICFAppError.icfNetwork("服务器响应异常")
                }
                if icfHTTP.statusCode == 423 {
                    throw ICFAppError.icfPaywallRequired
                }
                if icfHTTP.statusCode == 502 || icfHTTP.statusCode == 503 {
                    icfLastError = ICFAppError.icfNetwork("服务暂时不可用，请稍后重试")
                    if icfAttempt < icfRetry {
                        try? await Task.sleep(nanoseconds: UInt64(icfAttempt) * 1_000_000_000)
                        continue
                    }
                }
                return (icfData, icfHTTP)
            } catch let icfError as ICFAppError {
                if case .icfPaywallRequired = icfError { throw icfError }
                icfLastError = icfError
                if icfAttempt < icfRetry {
                    try? await Task.sleep(nanoseconds: UInt64(icfAttempt) * 1_000_000_000)
                    continue
                }
                throw icfError
            } catch {
                icfLastError = error
                if icfAttempt < icfRetry {
                    try? await Task.sleep(nanoseconds: UInt64(icfAttempt) * 1_000_000_000)
                    continue
                }
            }
        }
        throw ICFAppError.icfNetwork(icfLastError?.localizedDescription ?? "网络连接失败")
    }

    static func icfServerMessage(from icfObject: Any?) -> String? {
        guard let icfDictionary = icfObject as? [String: Any] else { return nil }
        for icfKey in ["msg", "message", "error"] {
            if let icfText = icfDictionary[icfKey] as? String, !icfText.isEmpty {
                return icfText
            }
        }
        return nil
    }

    static func icfStatusCode(from icfObject: Any?) -> Int? {
        guard let icfDictionary = icfObject as? [String: Any] else { return nil }
        if let icfNumber = icfDictionary["code"] as? NSNumber { return icfNumber.intValue }
        if let icfText = icfDictionary["code"] as? String { return Int(icfText) }
        return nil
    }
}
