import Photos
import SwiftUI

enum SwipeDecision { case keep, delete }

/// The queue of photos being reviewed in one session.
@MainActor
@Observable
final class DeckModel {
    let assets: [PHAsset]
    private(set) var index = 0

    init(assets: [PHAsset]) {
        self.assets = assets
        preheat()
    }

    var current: PHAsset? { assets.indices.contains(index) ? assets[index] : nil }
    var visible: [PHAsset] { Array(assets[min(index, assets.count)..<min(index + 2, assets.count)]) }
    var canUndo: Bool { index > 0 }
    var isFinished: Bool { index >= assets.count }

    func decide(_ decision: SwipeDecision, in decisions: Decisions) {
        guard let asset = current else { return }
        switch decision {
        case .keep: decisions.keep(asset.localIdentifier)
        case .delete: decisions.markForDeletion(asset.localIdentifier)
        }
        index += 1
        preheat()
    }

    func undo(in decisions: Decisions) {
        guard index > 0 else { return }
        index -= 1
        decisions.clear(assets[index].localIdentifier)
        preheat()
    }

    private func preheat() {
        ImageLoader.preheat(Array(assets[min(index, assets.count)..<min(index + 5, assets.count)]))
    }
}

struct DeckView: View {
    @Environment(PhotoLibrary.self) private var library
    let source: DeckSource

    @State private var model: DeckModel?
    @State private var offset: CGSize = .zero
    @State private var isFlinging = false
    @State private var showTrash = false
    @State private var showAbout = false

    private let swipeThreshold: CGFloat = 110

    var body: some View {
        Group {
            if let model {
                deck(model)
            } else {
                ProgressView()
            }
        }
        .navigationTitle(source.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                TrashButton(count: library.decisions.trashIDs.count) { showTrash = true }
            }
        }
        .sheet(isPresented: $showTrash) { TrashView() }
        .sheet(isPresented: $showAbout) { AboutView() }
        .task {
            if model == nil { model = DeckModel(assets: library.deckAssets(for: source)) }
        }
        .onDisappear { ImageLoader.stopAllCaching() }
    }

    private func deck(_ model: DeckModel) -> some View {
        VStack(spacing: 18) {
            DeckProgress(done: model.index, total: model.assets.count)
                .padding(.horizontal)

            ZStack {
                if model.isFinished {
                    FinishedView(
                        trashCount: library.decisions.trashIDs.count,
                        onReview: { showTrash = true },
                        onTip: { showAbout = true }
                    )
                    .transition(.opacity)
                }
                ForEach(model.visible, id: \.localIdentifier) { asset in
                    let isTop = asset.localIdentifier == model.current?.localIdentifier
                    PhotoCard(asset: asset, isActive: isTop)
                        .overlay { if isTop { SwipeOverlay(offset: offset.width) } }
                        .scaleEffect(isTop ? 1 : 0.94)
                        .offset(isTop ? offset : CGSize(width: 0, height: 14))
                        .rotationEffect(.degrees(isTop ? Double(offset.width) / 25 : 0))
                        .zIndex(isTop ? 1 : 0)
                        .allowsHitTesting(isTop)
                        .gesture(dragGesture(model))
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.94).combined(with: .opacity),
                            removal: .opacity
                        ))
                }
            }
            .padding(.horizontal)
            .frame(maxHeight: .infinity)

            HStack(spacing: 36) {
                RoundButton(systemImage: "xmark", tint: .red, diameter: 68, label: "Delete") {
                    fling(.delete, model)
                }
                .disabled(model.isFinished)
                RoundButton(systemImage: "arrow.uturn.backward", tint: .gray, diameter: 50, label: "Undo") {
                    undo(model)
                }
                .disabled(!model.canUndo)
                RoundButton(systemImage: "checkmark", tint: .green, diameter: 68, label: "Keep") {
                    fling(.keep, model)
                }
                .disabled(model.isFinished)
            }
        }
        .padding(.vertical)
        .sensoryFeedback(.impact(weight: .light), trigger: model.index)
    }

    private func dragGesture(_ model: DeckModel) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                guard !isFlinging else { return }
                offset = value.translation
            }
            .onEnded { value in
                guard !isFlinging else { return }
                let x = value.translation.width
                let predicted = value.predictedEndTranslation.width
                if x > swipeThreshold || predicted > 350 {
                    fling(.keep, model)
                } else if x < -swipeThreshold || predicted < -350 {
                    fling(.delete, model)
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { offset = .zero }
                }
            }
    }

    private func fling(_ decision: SwipeDecision, _ model: DeckModel) {
        guard !isFlinging, model.current != nil else { return }
        isFlinging = true
        let direction: CGFloat = decision == .keep ? 1 : -1
        withAnimation(.easeIn(duration: 0.18)) {
            offset = CGSize(width: direction * 700, height: offset.height + 40)
        } completion: {
            offset = .zero
            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                model.decide(decision, in: library.decisions)
            }
            isFlinging = false
        }
    }

    private func undo(_ model: DeckModel) {
        guard !isFlinging else { return }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            model.undo(in: library.decisions)
        }
    }
}

private struct DeckProgress: View {
    let done: Int
    let total: Int

    var body: some View {
        VStack(spacing: 6) {
            ProgressView(value: Double(done), total: Double(max(total, 1)))
            HStack {
                Text("\(done) reviewed")
                Spacer()
                Text("\(total - done) left")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
    }
}

/// Green/red tint and KEEP/DELETE stamp that fade in while dragging.
private struct SwipeOverlay: View {
    let offset: CGFloat

    var body: some View {
        let progress = min(abs(offset) / 110, 1)
        let isKeep = offset > 0
        let color: Color = isKeep ? .green : .red
        ZStack(alignment: isKeep ? .topLeading : .topTrailing) {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(color.opacity(0.22 * progress))
            Text(isKeep ? "KEEP" : "DELETE")
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(color)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(color, lineWidth: 4))
                .background(RoundedRectangle(cornerRadius: 10).fill(.white.opacity(0.85)))
                .rotationEffect(.degrees(isKeep ? -12 : 12))
                .padding(28)
                .opacity(offset == 0 ? 0 : progress)
        }
        .allowsHitTesting(false)
    }
}

private struct FinishedView: View {
    let trashCount: Int
    let onReview: () -> Void
    let onTip: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("All Caught Up", systemImage: "checkmark.circle")
        } description: {
            Text(trashCount > 0
                 ? "\(trashCount) item\(trashCount == 1 ? " is" : "s are") waiting in your delete list."
                 : "Nothing left to review here.")
        } actions: {
            if trashCount > 0 {
                Button("Review & Delete", action: onReview)
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
            }
            Button("Enjoying Pare? Leave a tip 💜", action: onTip)
                .font(.subheadline)
                .padding(.top, 8)
        }
    }
}

private struct RoundButton: View {
    let systemImage: String
    let tint: Color
    let diameter: CGFloat
    let label: String
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: diameter * 0.38, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: diameter, height: diameter)
                .background(Circle().fill(Color(.secondarySystemBackground)))
                .overlay(Circle().strokeBorder(tint.opacity(0.3), lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.35)
        .accessibilityLabel(label)
    }
}
