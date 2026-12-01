import AVKit
import Combine
import Photos
import SwiftUI

struct PhotoCard: View {
    let asset: PHAsset
    let isActive: Bool

    @State private var fileSize: Int64?
    @State private var player: AVPlayer?
    @State private var isPlaying = false

    private var isVideo: Bool { asset.mediaType == .video }

    var body: some View {
        ZStack {
            // Blurred fill behind the photo instead of black letterbox bars.
            // Kept in an overlay so the fill image can't affect the card's size.
            Color.black
                .overlay {
                    AssetImage(asset: asset, targetSize: ImageLoader.thumbnailSize, contentMode: .fill, showsProgress: false)
                        .blur(radius: 30)
                        .overlay(Color.black.opacity(0.25))
                }
                .clipped()
            AssetImage(asset: asset, targetSize: ImageLoader.cardSize, contentMode: .fit)
            if let player {
                PlayerView(player: player)
            }
            if isVideo && !isPlaying {
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.white.opacity(0.9))
                    .shadow(radius: 8)
            }
        }
        .overlay(alignment: .bottom) { infoBar }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .onTapGesture { if isVideo { togglePlayback() } }
        .task(id: asset.localIdentifier) {
            let asset = self.asset
            fileSize = await Task.detached { AssetInfo.fileSize(of: asset) }.value
        }
        .onChange(of: isActive) { _, active in if !active { pause() } }
        .onDisappear { pause() }
        .onReceive(NotificationCenter.default.publisher(for: AVPlayerItem.didPlayToEndTimeNotification)) { note in
            guard let item = note.object as? AVPlayerItem, item === player?.currentItem else { return }
            player?.seek(to: .zero)
            isPlaying = false
        }
    }

    private var infoBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(asset.creationDate?.formatted(date: .abbreviated, time: .shortened) ?? "Unknown date")
                .font(.subheadline.weight(.semibold))
            HStack(spacing: 6) {
                if isVideo {
                    Tag(text: Duration.seconds(asset.duration).formatted(.time(pattern: .minuteSecond)), systemImage: "video.fill")
                }
                if asset.mediaSubtypes.contains(.photoScreenshot) {
                    Tag(text: "Screenshot", systemImage: "camera.viewfinder")
                }
                if asset.mediaSubtypes.contains(.photoLive) {
                    Tag(text: "Live", systemImage: "livephoto")
                }
                if let fileSize, fileSize > 0 {
                    Tag(text: formatBytes(fileSize), systemImage: "internaldrive")
                }
            }
        }
        .foregroundStyle(.white)
        .padding(16)
        .padding(.top, 24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LinearGradient(colors: [.clear, .black.opacity(0.65)], startPoint: .top, endPoint: .bottom))
        .allowsHitTesting(false)
    }

    private func togglePlayback() {
        if let player {
            if isPlaying { player.pause() } else { player.play() }
            isPlaying.toggle()
            return
        }
        isPlaying = true
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        let options = PHVideoRequestOptions()
        options.isNetworkAccessAllowed = true
        options.deliveryMode = .automatic
        PHImageManager.default().requestPlayerItem(forVideo: asset, options: options) { item, _ in
            guard let item else { return }
            DispatchQueue.main.async {
                let newPlayer = AVPlayer(playerItem: item)
                player = newPlayer
                if isPlaying { newPlayer.play() }
            }
        }
    }

    private func pause() {
        player?.pause()
        isPlaying = false
    }
}

private struct Tag: View {
    let text: String
    let systemImage: String

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.white.opacity(0.2), in: Capsule())
    }
}

struct PlayerView: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerUIView {
        let view = PlayerUIView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        view.playerLayer.videoGravity = .resizeAspect
        view.playerLayer.player = player
        return view
    }

    func updateUIView(_ uiView: PlayerUIView, context: Context) {
        uiView.playerLayer.player = player
    }

    final class PlayerUIView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }
}
