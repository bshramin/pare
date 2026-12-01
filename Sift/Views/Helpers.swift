import Photos
import SwiftUI

func formatBytes(_ bytes: Int64) -> String {
    ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
}

@MainActor
func openAppSettings() {
    guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
    UIApplication.shared.open(url)
}

/// Loads a PHAsset image, showing a quick preview first and then the full-quality version.
struct AssetImage: View {
    let asset: PHAsset
    let targetSize: CGSize
    var contentMode: ContentMode = .fit
    var showsProgress = true

    @State private var image: UIImage?
    @State private var loadedID: String?

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else if showsProgress {
                ProgressView().tint(.white)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: asset.localIdentifier) {
            if loadedID != asset.localIdentifier { image = nil }
            let mode: PHImageContentMode = contentMode == .fill ? .aspectFill : .aspectFit
            for await result in ImageLoader.images(for: asset, targetSize: targetSize, contentMode: mode) {
                image = result
                loadedID = asset.localIdentifier
            }
        }
    }
}

struct Thumbnail: View {
    let asset: PHAsset?

    var body: some View {
        Rectangle()
            .fill(Color(.secondarySystemFill))
            .overlay {
                if let asset {
                    AssetImage(asset: asset, targetSize: ImageLoader.thumbnailSize, contentMode: .fill, showsProgress: false)
                }
            }
            .clipped()
    }
}

struct TrashButton: View {
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: count > 0 ? "trash.fill" : "trash")
                if count > 0 {
                    Text("\(count)").monospacedDigit()
                }
            }
        }
        .tint(count > 0 ? Color.red : nil)
        .accessibilityLabel("Delete list, \(count) items")
    }
}
