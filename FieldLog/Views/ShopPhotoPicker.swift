import SwiftUI
import PhotosUI
import AVFoundation

struct ShopPhotoPicker: View {
    let model: HomeViewModel
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var selection: PhotosPickerItem?
    @State private var showingCamera = false

    private var hasCamera: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Shopfront photo")
            if model.loadingPhoto {
                HStack {
                    ProgressView()
                    Text("Loading photo…")
                    Spacer()
                    Button("Cancel", action: model.cancelPhotoLoad)
                        .frame(minHeight: 44)
                }
            } else {
                let layout = typeSize >= .xxLarge ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
                layout {
                    if let data = model.draft.photo {
                        if let image = UIImage(data: data) {
                            Image(uiImage: image)
                                .resizable().scaledToFill().frame(width: 56, height: 48)
                                .clipShape(.rect(cornerRadius: 10))
                                .accessibilityLabel("Shopfront photo")
                        }
                        Button(role: .destructive) {
                            model.draft.photo = nil
                        } label: {
                            Label("Remove", systemImage: "trash")
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .foregroundStyle(Color.warning)
                                .panel()
                        }
                        .accessibilityLabel("Remove shopfront photo")
                    } else {
                        Group {
                            if hasCamera {
                                Button(action: openCamera) {
                                    Label("Take photo", systemImage: "camera.fill")
                                        .frame(maxWidth: .infinity, minHeight: 48)
                                        .contentShape(.rect)
                                }
                            }
                            PhotosPicker(selection: $selection, matching: .images) {
                                Label("Gallery", systemImage: "photo.on.rectangle")
                                    .frame(maxWidth: .infinity, minHeight: 48)
                                    .contentShape(.rect)
                            }
                        }
                        .foregroundStyle(Color.lagoonTint)
                        .panel()
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .font(.subheadline.weight(.semibold))
        .onChange(of: selection) { _, item in
            guard let item else { return }
            selection = nil
            model.loadPhoto { try? await item.loadTransferable(type: Data.self) }
        }
        .fullScreenCover(isPresented: $showingCamera) {
            CameraView { image in
                showingCamera = false
                model.loadPhoto { image.jpegData(compressionQuality: 0.9) }
            }
            .ignoresSafeArea()
        }
    }

    private func openCamera() {
        Task {
            if await AVCaptureDevice.requestAccess(for: .video) {
                showingCamera = true
            } else {
                model.error = "Allow camera access in iOS Settings or choose a photo from your library."
            }
        }
    }
}

private struct CameraView: UIViewControllerRepresentable {
    let onCapture: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let controller = UIImagePickerController()
        controller.sourceType = .camera
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: CameraView
        init(parent: CameraView) { self.parent = parent }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.onCapture(image)
            } else {
                parent.dismiss()
            }
        }
    }
}
