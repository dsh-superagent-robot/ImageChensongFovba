// Architecture: MVIStateMachine
// Layer: Presentation
import SwiftUI
import UIKit

extension Color {
    init(icfHex: UInt32, icfAlpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((icfHex >> 16) & 0xFF) / 255.0,
            green: Double((icfHex >> 8) & 0xFF) / 255.0,
            blue: Double(icfHex & 0xFF) / 255.0,
            opacity: icfAlpha
        )
    }
}

enum ICFColors {
    static let icfInk = Color(icfHex: 0x010101)
    static let icfTabBar = Color(icfHex: 0x080808)
    static let icfHeader = Color(icfHex: 0x1F1F1F)
    static let icfCanvas = Color(icfHex: 0x2A2A2A)
    static let icfCard = Color(icfHex: 0x171717)
    static let icfOrange = Color(icfHex: 0xEE9035)
    static let icfOrangeBright = Color(icfHex: 0xFD991E)
    static let icfOrangeDeep = Color(icfHex: 0xE18224)
    static let icfRed = Color(icfHex: 0xFF4442)
    static let icfDanger = Color(icfHex: 0xE95D58)
    static let icfSecondary = Color(icfHex: 0x8B93AA)
    static let icfMuted = Color(icfHex: 0x9196A5)
    static let icfSoft = Color(icfHex: 0xB5BAC9)
    static let icfPale = Color(icfHex: 0xC2C7CE)
    static let icfPaper = Color(icfHex: 0xF6F5FA)
    static let icfParameterBackground = Color(icfHex: 0xF8F7FB)
    static let icfCardBlue = Color(icfHex: 0x8B93AA)
}

extension UIColor {
    convenience init(icfHex: UInt32, icfAlpha: CGFloat = 1.0) {
        self.init(
            red: CGFloat((icfHex >> 16) & 0xFF) / 255.0,
            green: CGFloat((icfHex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(icfHex & 0xFF) / 255.0,
            alpha: icfAlpha
        )
    }
}

enum ICFMetrics {
    static let icfScreenPadding: CGFloat = 16
    static let icfCardRadius: CGFloat = 14
    static let icfSmallRadius: CGFloat = 10
    static let icfButtonRadius: CGFloat = 25
}

struct ICFPrimaryButtonStyle: ButtonStyle {
    var icfBackground: Color = ICFColors.icfOrange
    var icfForeground: Color = .white
    var icfHeight: CGFloat = 50

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(icfForeground)
            .frame(maxWidth: .infinity)
            .frame(height: icfHeight)
            .background(icfBackground.opacity(configuration.isPressed ? 0.78 : 1))
            .clipShape(RoundedRectangle(cornerRadius: ICFMetrics.icfButtonRadius, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: ICFMetrics.icfButtonRadius, style: .continuous))
    }
}

struct ICFCapsuleButtonStyle: ButtonStyle {
    var icfBackground: Color = .white
    var icfForeground: Color = ICFColors.icfCardBlue
    var icfBorder: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(icfForeground)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(icfBackground.opacity(configuration.isPressed ? 0.82 : 1))
            .overlay {
                if let icfBorder {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(icfBorder, lineWidth: 1)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

struct ICFToast: Identifiable, Equatable {
    let id = UUID()
    let icfText: String
    var icfIsError = false
}

struct ICFToastOverlay: ViewModifier {
    @Binding var icfToast: ICFToast?

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if let icfToast {
                Text(icfToast.icfText)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(icfToast.icfIsError ? ICFColors.icfDanger : Color.black.opacity(0.82))
                    .clipShape(Capsule())
                    .padding(.top, 58)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .task(id: icfToast.id) {
                        try? await Task.sleep(nanoseconds: 2_200_000_000)
                        withAnimation { self.icfToast = nil }
                    }
                    .zIndex(99)
            }
        }
        .animation(.easeInOut(duration: 0.22), value: icfToast)
    }
}

extension View {
    func icfToastHost(_ icfToast: Binding<ICFToast?>) -> some View {
        modifier(ICFToastOverlay(icfToast: icfToast))
    }

    func icfNavigationChrome() -> some View {
        self
            .toolbarBackground(ICFColors.icfInk, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }

    func icfDarkPage() -> some View {
        background(ICFColors.icfInk.ignoresSafeArea())
    }
}

struct ICFRemoteImage: View {
    let icfUrl: String
    var icfContentMode: ContentMode = .fill

    @State private var icfImage: UIImage?

    var body: some View {
        Group {
            if let icfImage {
                Image(uiImage: icfImage)
                    .resizable()
                    .aspectRatio(contentMode: icfContentMode)
            } else {
                Rectangle().fill(Color.white.opacity(0.06))
            }
        }
        .task(id: icfUrl) {
            guard let icfURL = URL(string: icfUrl), !icfUrl.isEmpty else { return }
            if let icfCached = ICFImageCache.shared.icfObject(for: icfURL) {
                icfImage = icfCached
                return
            }
            guard let (icfData, _) = try? await URLSession.shared.data(from: icfURL),
                  let icfLoaded = UIImage(data: icfData) else { return }
            ICFImageCache.shared.icfInsert(icfLoaded, for: icfURL)
            icfImage = icfLoaded
        }
    }
}

final class ICFImageCache: @unchecked Sendable {
    static let shared = ICFImageCache()
    private let icfCache = NSCache<NSURL, UIImage>()

    func icfObject(for icfUrl: URL) -> UIImage? {
        icfCache.object(forKey: icfUrl as NSURL)
    }

    func icfInsert(_ icfImage: UIImage, for icfUrl: URL) {
        icfCache.setObject(icfImage, forKey: icfUrl as NSURL)
    }
}

enum ICFImageTool {
    static func icfResized(_ icfImage: UIImage, icfMaxDimension: CGFloat) -> UIImage {
        let icfSize = icfImage.size
        let icfLargest = max(icfSize.width, icfSize.height)
        guard icfLargest > icfMaxDimension, icfLargest > 0 else { return icfImage }
        let icfScale = icfMaxDimension / icfLargest
        let icfTarget = CGSize(width: max(1, floor(icfSize.width * icfScale)), height: max(1, floor(icfSize.height * icfScale)))
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = false
        return UIGraphicsImageRenderer(size: icfTarget, format: icfFormat).image { _ in
            icfImage.draw(in: CGRect(origin: .zero, size: icfTarget))
        }
    }

    static func icfThumbnail(_ icfImage: UIImage, icfWidth: CGFloat) -> UIImage {
        let icfRatio = icfImage.size.height / max(icfImage.size.width, 1)
        let icfSize = CGSize(width: icfWidth, height: max(1, icfWidth * icfRatio))
        let icfFormat = UIGraphicsImageRendererFormat()
        icfFormat.scale = 1
        icfFormat.opaque = true
        return UIGraphicsImageRenderer(size: icfSize, format: icfFormat).image { _ in
            icfImage.draw(in: CGRect(origin: .zero, size: icfSize))
        }
    }

    static func icfSquare(_ icfImage: UIImage) -> UIImage {
        let icfSide = min(icfImage.size.width, icfImage.size.height)
        let icfRect = CGRect(
            x: (icfImage.size.width - icfSide) / 2,
            y: (icfImage.size.height - icfSide) / 2,
            width: icfSide,
            height: icfSide
        )
        guard let icfCG = icfImage.cgImage?.cropping(to: icfRect) else { return icfImage }
        return UIImage(cgImage: icfCG, scale: 1, orientation: icfImage.imageOrientation)
    }

    @MainActor
    static func icfGradientArtwork(
        icfTitle: String,
        icfColors: [Color] = [Color(icfHex: 0xC9885F), Color(icfHex: 0x5D6A82)],
        icfSize: CGSize = CGSize(width: 600, height: 800)
    ) -> UIImage {
        let icfView = ZStack {
            LinearGradient(colors: icfColors, startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(.white.opacity(0.18)).frame(width: icfSize.width * 0.6).blur(radius: 40)
                .offset(x: icfSize.width * 0.2, y: -icfSize.height * 0.25)
            VStack(spacing: 14) {
                Image(systemName: "camera.aperture")
                    .font(.system(size: 54, weight: .ultraLight))
                    .foregroundStyle(.white.opacity(0.9))
                Text(icfTitle)
                    .font(.system(size: 30, weight: .semibold, design: .serif))
                    .foregroundStyle(.white)
                Text("RETRO CCD")
                    .font(.system(size: 11, weight: .medium))
                    .tracking(6)
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .frame(width: icfSize.width, height: icfSize.height)
        let icfRenderer = ImageRenderer(content: icfView)
        icfRenderer.scale = 1
        return icfRenderer.uiImage ?? UIImage()
    }
}

struct ICFAsyncButton<Label: View>: View {
    var icfAction: () async -> Void
    var icfLabel: () -> Label
    @State private var icfWorking = false

    init(icfAction: @escaping () async -> Void, @ViewBuilder icfLabel: @escaping () -> Label) {
        self.icfAction = icfAction
        self.icfLabel = icfLabel
    }

    var body: some View {
        Button {
            guard !icfWorking else { return }
            icfWorking = true
            Task {
                await icfAction()
                icfWorking = false
            }
        } label: {
            icfLabel()
        }
        .disabled(icfWorking)
    }
}
