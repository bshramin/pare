import Foundation
import Observation

/// Keep/delete choices, persisted to disk so progress survives relaunches.
@MainActor
@Observable
final class Decisions {
    private(set) var kept: Set<String> = []
    private(set) var trashIDs: [String] = []      // in the order they were swiped
    private(set) var trashSet: Set<String> = []
    private(set) var freedBytes: Int64 = 0
    private(set) var deletedCount = 0

    @ObservationIgnored private var saveTask: Task<Void, Never>?

    private struct Saved: Codable {
        var kept: [String]
        var trash: [String]
        var freedBytes: Int64
        var deletedCount: Int
    }

    private static var fileURL: URL {
        let dir = URL.applicationSupportDirectory
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appending(path: "decisions.json")
    }

    init() {
        guard let data = try? Data(contentsOf: Self.fileURL),
              let saved = try? JSONDecoder().decode(Saved.self, from: data) else { return }
        kept = Set(saved.kept)
        trashIDs = saved.trash
        trashSet = Set(saved.trash)
        freedBytes = saved.freedBytes
        deletedCount = saved.deletedCount
    }

    // MARK: Queries

    func isReviewed(_ id: String) -> Bool { kept.contains(id) || trashSet.contains(id) }

    // MARK: Changes

    func keep(_ id: String) {
        removeFromTrash(id)
        kept.insert(id)
        scheduleSave()
    }

    func markForDeletion(_ id: String) {
        kept.remove(id)
        if trashSet.insert(id).inserted { trashIDs.append(id) }
        scheduleSave()
    }

    /// Forget any decision about this item (used by undo).
    func clear(_ id: String) {
        kept.remove(id)
        removeFromTrash(id)
        scheduleSave()
    }

    func keepAllTrashed() {
        kept.formUnion(trashIDs)
        trashIDs = []
        trashSet = []
        scheduleSave()
    }

    func didDelete(_ ids: [String], bytes: Int64) {
        let deleted = Set(ids)
        trashIDs.removeAll { deleted.contains($0) }
        trashSet.subtract(deleted)
        deletedCount += ids.count
        freedBytes += bytes
        saveNow()
    }

    /// Drop delete-list entries for items that no longer exist (deleted elsewhere).
    func pruneTrash(isPresent: (String) -> Bool) {
        let filtered = trashIDs.filter(isPresent)
        guard filtered.count != trashIDs.count else { return }
        trashIDs = filtered
        trashSet = Set(filtered)
        scheduleSave()
    }

    func resetKept() {
        kept = []
        scheduleSave()
    }

    private func removeFromTrash(_ id: String) {
        if trashSet.remove(id) != nil {
            trashIDs.removeAll { $0 == id }
        }
    }

    // MARK: Persistence

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    func saveNow() {
        saveTask?.cancel()
        let saved = Saved(kept: Array(kept), trash: trashIDs, freedBytes: freedBytes, deletedCount: deletedCount)
        guard let data = try? JSONEncoder().encode(saved) else { return }
        try? data.write(to: Self.fileURL, options: .atomic)
    }
}
