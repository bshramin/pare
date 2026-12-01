import Observation
import Photos
import UIKit

struct MonthGroup: Identifiable, Hashable {
    let id: String          // "2026-11"
    let title: String       // "November 2026"
    let assetIDs: [String]  // newest first
}

enum DeckSource: Hashable {
    case newest
    case shuffled
    case month(MonthGroup)

    var title: String {
        switch self {
        case .newest: "Newest First"
        case .shuffled: "Shuffle"
        case .month(let month): month.title
        }
    }
}

struct LibrarySnapshot {
    var assets: [String: PHAsset] = [:]
    var allIDs: [String] = []
    var months: [MonthGroup] = []
}

/// Reads the photo library, groups it by month, and performs deletions.
@MainActor
@Observable
final class PhotoLibrary {
    private(set) var status: PHAuthorizationStatus
    private(set) var months: [MonthGroup] = []
    private(set) var allIDs: [String] = []
    private(set) var hasLoaded = false
    let decisions = Decisions()

    @ObservationIgnored private var assetsByID: [String: PHAsset] = [:]
    @ObservationIgnored private var changeObserver: LibraryChangeObserver?
    @ObservationIgnored private var reloadTask: Task<Void, Never>?

    init() {
        status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        if isAuthorized {
            startObserving()
            Task { await load() }
        }
    }

    var isAuthorized: Bool { status == .authorized || status == .limited }

    // MARK: Access

    func requestAccess() async {
        status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        if isAuthorized {
            startObserving()
            await load()
        }
    }

    func refreshStatus() {
        let current = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        guard current != status else { return }
        status = current
        if isAuthorized {
            startObserving()
            scheduleReload()
        }
    }

    private func startObserving() {
        guard changeObserver == nil else { return }
        let observer = LibraryChangeObserver { [weak self] in
            Task { @MainActor in self?.scheduleReload() }
        }
        PHPhotoLibrary.shared().register(observer)
        changeObserver = observer
    }

    // MARK: Loading

    func scheduleReload() {
        reloadTask?.cancel()
        reloadTask = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            await load()
        }
    }

    func load() async {
        let snapshot = await Task.detached(priority: .userInitiated) {
            PhotoLibrary.fetchSnapshot()
        }.value
        assetsByID = snapshot.assets
        allIDs = snapshot.allIDs
        months = snapshot.months
        decisions.pruneTrash { snapshot.assets[$0] != nil }
        hasLoaded = true
    }

    nonisolated static func fetchSnapshot() -> LibrarySnapshot {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.predicate = NSPredicate(
            format: "mediaType == %d OR mediaType == %d",
            PHAssetMediaType.image.rawValue, PHAssetMediaType.video.rawValue
        )
        let result = PHAsset.fetchAssets(with: options)

        var snapshot = LibrarySnapshot()
        snapshot.assets.reserveCapacity(result.count)
        snapshot.allIDs.reserveCapacity(result.count)

        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("MMMMyyyy")

        var currentKey: String?
        var currentTitle = ""
        var currentIDs: [String] = []

        for i in 0..<result.count {
            let asset = result.object(at: i)
            let id = asset.localIdentifier
            snapshot.assets[id] = asset
            snapshot.allIDs.append(id)

            let key: String
            let title: String
            if let date = asset.creationDate {
                let parts = calendar.dateComponents([.year, .month], from: date)
                key = String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 0)
                title = formatter.string(from: date)
            } else {
                key = "undated"
                title = "Undated"
            }

            if key != currentKey {
                if let currentKey, !currentIDs.isEmpty {
                    snapshot.months.append(MonthGroup(id: currentKey, title: currentTitle, assetIDs: currentIDs))
                }
                currentKey = key
                currentTitle = title
                currentIDs = []
            }
            currentIDs.append(id)
        }
        if let currentKey, !currentIDs.isEmpty {
            snapshot.months.append(MonthGroup(id: currentKey, title: currentTitle, assetIDs: currentIDs))
        }
        return snapshot
    }

    // MARK: Queries

    func asset(for id: String) -> PHAsset? { assetsByID[id] }

    func remaining(in ids: [String]) -> Int {
        ids.reduce(0) { $0 + (decisions.isReviewed($1) ? 0 : 1) }
    }

    func deckAssets(for source: DeckSource) -> [PHAsset] {
        switch source {
        case .newest: unreviewed(allIDs)
        case .shuffled: unreviewed(allIDs).shuffled()
        case .month(let month): unreviewed(month.assetIDs)
        }
    }

    private func unreviewed(_ ids: [String]) -> [PHAsset] {
        ids.compactMap { decisions.isReviewed($0) ? nil : assetsByID[$0] }
    }

    func trashedAssets() -> [PHAsset] {
        decisions.trashIDs.compactMap { assetsByID[$0] }
    }

    // MARK: Deleting

    /// Deletes everything in the delete list. iOS shows its own confirmation;
    /// deleted items go to Recently Deleted for 30 days.
    func deleteTrashed() async throws {
        let ids = decisions.trashIDs
        let assets = ids.compactMap { assetsByID[$0] }
        guard !assets.isEmpty else {
            decisions.didDelete(ids, bytes: 0)
            return
        }
        let bytes = await Task.detached { AssetInfo.totalSize(of: assets) }.value
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.deleteAssets(assets as NSArray)
        }
        decisions.didDelete(ids, bytes: bytes)
        scheduleReload()
    }
}

final class LibraryChangeObserver: NSObject, PHPhotoLibraryChangeObserver {
    private let onChange: @Sendable () -> Void

    init(onChange: @escaping @Sendable () -> Void) {
        self.onChange = onChange
    }

    func photoLibraryDidChange(_ changeInstance: PHChange) {
        onChange()
    }
}
