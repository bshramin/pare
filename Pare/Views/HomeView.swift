import SwiftUI

struct HomeView: View {
    @Environment(PhotoLibrary.self) private var library
    @State private var showTrash = false
    @State private var showAbout = false
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Pare")
                .navigationDestination(for: DeckSource.self) { DeckView(source: $0) }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Menu {
                            Button("About & Tip Jar", systemImage: "heart") { showAbout = true }
                            Button("Reset Progress", systemImage: "arrow.counterclockwise", role: .destructive) {
                                confirmReset = true
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        TrashButton(count: library.decisions.trashIDs.count) { showTrash = true }
                    }
                }
                .sheet(isPresented: $showTrash) { TrashView() }
                .sheet(isPresented: $showAbout) { AboutView() }
                .confirmationDialog("Reset progress?", isPresented: $confirmReset, titleVisibility: .visible) {
                    Button("Reset", role: .destructive) { library.decisions.resetKept() }
                } message: {
                    Text("Photos you kept will come back for review. Your delete list stays as is.")
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        if !library.hasLoaded {
            ProgressView("Loading your library…")
        } else if library.allIDs.isEmpty {
            ContentUnavailableView(
                "No Photos", systemImage: "photo.on.rectangle",
                description: Text("There's nothing in your library to review.")
            )
        } else {
            let remaining = library.remaining(in: library.allIDs)
            List {
                if library.status == .limited {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Limited access", systemImage: "exclamationmark.triangle.fill")
                                .font(.headline)
                                .foregroundStyle(.orange)
                            Text("Pare only sees the photos you picked. Allow full access to review everything.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Button("Open Settings") { openAppSettings() }
                        }
                    }
                }
                Section {
                    StatsHeader(
                        total: library.allIDs.count,
                        reviewed: library.allIDs.count - remaining,
                        freed: library.decisions.freedBytes
                    )
                }
                Section {
                    NavigationLink(value: DeckSource.shuffled) {
                        QuickRow(title: "Shuffle", systemImage: "shuffle", remaining: remaining)
                    }
                    NavigationLink(value: DeckSource.newest) {
                        QuickRow(title: "Newest First", systemImage: "clock.arrow.circlepath", remaining: remaining)
                    }
                }
                Section("By Month") {
                    ForEach(library.months) { month in
                        NavigationLink(value: DeckSource.month(month)) {
                            MonthRow(month: month)
                        }
                    }
                }
                Section {
                    SupportRow { showAbout = true }
                }
            }
        }
    }
}

struct StatsHeader: View {
    let total: Int
    let reviewed: Int
    let freed: Int64

    var body: some View {
        HStack(spacing: 0) {
            stat(total.formatted(), "In Library")
            Divider()
            stat(reviewed.formatted(), "Reviewed")
            Divider()
            stat(freed > 0 ? formatBytes(freed) : "0 MB", "Freed")
        }
        .padding(.vertical, 4)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title3.bold())
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct SupportRow: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "heart.fill")
                    .font(.title2)
                    .foregroundStyle(.pink)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Support Pare").font(.headline)
                    Text("Free and ad-free, made by one person.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct QuickRow: View {
    let title: String
    let systemImage: String
    let remaining: Int

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text("\(remaining.formatted()) to review")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: systemImage).foregroundStyle(.tint)
        }
    }
}

struct MonthRow: View {
    @Environment(PhotoLibrary.self) private var library
    let month: MonthGroup

    var body: some View {
        let total = month.assetIDs.count
        let remaining = library.remaining(in: month.assetIDs)
        HStack(spacing: 12) {
            Thumbnail(asset: month.assetIDs.first.flatMap { library.asset(for: $0) })
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(month.title).font(.headline)
                Text(remaining == 0 ? "All done" : "\(remaining) of \(total) left")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ProgressView(value: Double(total - remaining), total: Double(max(total, 1)))
                    .tint(remaining == 0 ? Color.green : Color.accentColor)
            }
            if remaining == 0 {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .font(.title3)
            }
        }
        .padding(.vertical, 2)
    }
}
