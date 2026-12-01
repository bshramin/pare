import Photos
import SwiftUI

struct TrashView: View {
    @Environment(PhotoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State private var totalBytes: Int64?
    @State private var isDeleting = false
    @State private var errorMessage: String?

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 2)]

    var body: some View {
        let assets = library.trashedAssets()
        NavigationStack {
            Group {
                if assets.isEmpty {
                    ContentUnavailableView(
                        "Nothing to Delete", systemImage: "trash",
                        description: Text("Photos you swipe left on land here. Nothing is deleted until you confirm.")
                    )
                } else {
                    ScrollView {
                        Text("Tap a photo to keep it instead.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                        LazyVGrid(columns: columns, spacing: 2) {
                            ForEach(assets, id: \.localIdentifier) { asset in
                                Button {
                                    withAnimation { library.decisions.keep(asset.localIdentifier) }
                                } label: {
                                    Thumbnail(asset: asset)
                                        .aspectRatio(1, contentMode: .fit)
                                        .overlay(alignment: .bottomLeading) {
                                            if asset.mediaType == .video {
                                                Image(systemName: "video.fill")
                                                    .font(.caption)
                                                    .foregroundStyle(.white)
                                                    .shadow(radius: 2)
                                                    .padding(6)
                                            }
                                        }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .safeAreaInset(edge: .bottom) { deleteBar(count: assets.count) }
                }
            }
            .navigationTitle("Delete List")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                if !assets.isEmpty {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Keep All") { withAnimation { library.decisions.keepAllTrashed() } }
                    }
                }
            }
            .task(id: assets.count) {
                totalBytes = nil
                let snapshot = assets
                totalBytes = await Task.detached { AssetInfo.totalSize(of: snapshot) }.value
            }
            .alert("Couldn't Delete", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func deleteBar(count: Int) -> some View {
        VStack(spacing: 6) {
            Button {
                Task { await deleteAll() }
            } label: {
                HStack(spacing: 8) {
                    if isDeleting { ProgressView().tint(.white) }
                    Text("Delete \(count) Item\(count == 1 ? "" : "s")")
                    if let totalBytes, totalBytes > 0 {
                        Text("· \(formatBytes(totalBytes))").opacity(0.85)
                    }
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .controlSize(.large)
            .disabled(isDeleting)
            Text("Deleted items stay in Recently Deleted for 30 days.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.bar)
    }

    private func deleteAll() async {
        isDeleting = true
        defer { isDeleting = false }
        do {
            try await library.deleteTrashed()
        } catch let error as PHPhotosError where error.code == .userCancelled {
            // User tapped "Don't Allow" on the system prompt; keep the list.
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
