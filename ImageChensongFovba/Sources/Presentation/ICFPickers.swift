// Architecture: MVIStateMachine
// Layer: Presentation
@preconcurrency import PhotosUI
import SwiftUI
import UIKit

struct ICFPhotoPickerModifier: ViewModifier {
    @Binding var icfIsPresented: Bool
    let icfSelectionLimit: Int
    let icfCropsSquare: Bool
    let icfOnImages: ([UIImage]) -> Void

    @State private var icfSelection: [PhotosPickerItem] = []

    func body(content: Content) -> some View {
        content
            .photosPicker(
                isPresented: $icfIsPresented,
                selection: $icfSelection,
                maxSelectionCount: max(1, icfSelectionLimit),
                matching: .images,
                photoLibrary: .shared()
            )
            .onChange(of: icfSelection) { icfItems in
                guard !icfItems.isEmpty else { return }
                Task {
                    var icfImages: [UIImage] = []
                    for icfItem in icfItems {
                        if let icfData = try? await icfItem.loadTransferable(type: Data.self),
                           let icfImage = UIImage(data: icfData) {
                            icfImages.append(icfCropsSquare ? ICFImageTool.icfSquare(icfImage) : icfImage)
                        }
                    }
                    icfSelection = []
                    if !icfImages.isEmpty {
                        icfOnImages(icfImages)
                    }
                }
            }
    }
}

extension View {
    func icfPhotoPicker(
        icfIsPresented: Binding<Bool>,
        icfSelectionLimit: Int = 1,
        icfCropsSquare: Bool = false,
        icfOnImages: @escaping ([UIImage]) -> Void
    ) -> some View {
        modifier(
            ICFPhotoPickerModifier(
                icfIsPresented: icfIsPresented,
                icfSelectionLimit: icfSelectionLimit,
                icfCropsSquare: icfCropsSquare,
                icfOnImages: icfOnImages
            )
        )
    }
}

struct ICFCameraPicker: UIViewControllerRepresentable {
    let icfOnImage: (UIImage) -> Void
    @Environment(\.dismiss) private var icfDismiss

    func makeCoordinator() -> Coordinator {
        Coordinator(icfOnImage: icfOnImage, icfDismiss: { icfDismiss() })
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let icfPicker = UIImagePickerController()
        icfPicker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        icfPicker.delegate = context.coordinator
        icfPicker.allowsEditing = false
        return icfPicker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let icfOnImage: (UIImage) -> Void
        let icfDismiss: () -> Void

        init(icfOnImage: @escaping (UIImage) -> Void, icfDismiss: @escaping () -> Void) {
            self.icfOnImage = icfOnImage
            self.icfDismiss = icfDismiss
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let icfImage = info[.originalImage] as? UIImage {
                icfOnImage(icfImage)
            }
            icfDismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            icfDismiss()
        }
    }
}

struct ICFShareSheet: UIViewControllerRepresentable {
    let icfItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: icfItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

