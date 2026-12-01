import Photos
import UIKit

enum ImageLoader {
    static let manager = PHCachingImageManager()
    /// Fixed pixel size for card images so preheated images hit the cache.
    static let cardSize = CGSize(width: 1200, height: 1800)
    static let thumbnailSize = CGSize(width: 300, height: 300)

    static func options() -> PHImageRequestOptions {
        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true   // pull from iCloud if needed
        return options
    }

    /// Streams a fast low-quality image first, then the final one.
    static func images(for asset: PHAsset, targetSize: CGSize, contentMode: PHImageContentMode) -> AsyncStream<UIImage> {
        AsyncStream { continuation in
            let requestID = manager.requestImage(
                for: asset, targetSize: targetSize, contentMode: contentMode, options: options()
            ) { image, info in
                if let image { continuation.yield(image) }
                let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
                if !isDegraded { continuation.finish() }
            }
            continuation.onTermination = { _ in manager.cancelImageRequest(requestID) }
        }
    }

    static func preheat(_ assets: [PHAsset]) {
        guard !assets.isEmpty else { return }
        manager.startCachingImages(for: assets, targetSize: cardSize, contentMode: .aspectFit, options: options())
    }

    static func stopAllCaching() {
        manager.stopCachingImagesForAllAssets()
    }
}

enum AssetInfo {
    /// On-device size of all resources for an asset (photo + Live Photo video, edits, etc.).
    static func fileSize(of asset: PHAsset) -> Int64 {
        PHAssetResource.assetResources(for: asset).reduce(into: Int64(0)) { total, resource in
            if let size = resource.value(forKey: "fileSize") as? Int64 { total += size }
        }
    }

    static func totalSize(of assets: [PHAsset]) -> Int64 {
        assets.reduce(0) { $0 + fileSize(of: $1) }
    }
}
