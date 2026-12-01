import StoreKit
import SwiftUI

struct AboutView: View {
    @Environment(PhotoLibrary.self) private var library
    @Environment(TipJar.self) private var tipJar
    @Environment(\.dismiss) private var dismiss
    @Environment(\.purchase) private var purchase
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    header
                    if library.decisions.deletedCount > 0 { impactCard }
                    storyCard
                    tipCard
                    infoCard
                    Text("Your photos never leave your iPhone.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task { await tipJar.loadProducts() }
            .overlay { if tipJar.showThanks { ThanksOverlay { tipJar.showThanks = false } } }
            .alert("Couldn't Complete Tip", isPresented: Binding(
                get: { tipJar.errorMessage != nil },
                set: { if !$0 { tipJar.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(tipJar.errorMessage ?? "")
            }
        }
    }

    // MARK: Sections

    private var header: some View {
        VStack(spacing: 8) {
            Image("AppIconImage")
                .resizable()
                .frame(width: 88, height: 88)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
            Text("Sift").font(.title.bold())
            Text("Free. No ads. No tracking.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 8)
    }

    private var impactCard: some View {
        let d = library.decisions
        return HStack(spacing: 14) {
            Image(systemName: "sparkles")
                .font(.title2)
                .foregroundStyle(.tint)
            Text("You've cleared **\(d.deletedCount.formatted()) item\(d.deletedCount == 1 ? "" : "s")** and freed **\(formatBytes(d.freedBytes))** with Sift.")
                .font(.subheadline)
            Spacer(minLength: 0)
        }
        .card()
    }

    private var storyCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Hi, I'm the developer 👋")
                .font(.headline)
            Text("Sift is made by just me: one person, building it in my spare time. I made it because cleaning up your camera roll shouldn't mean paying for a subscription or sitting through ads.")
            Text("Sift is free and I want to keep it that way. But keeping it alive isn't free: Apple charges **$99 every year** just to keep an app on the App Store, before any of my time.")
            Text("If Sift helped you free up some space, a small tip covers those costs and keeps Sift free for everyone. It genuinely makes my day. 💜")
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var tipCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Leave a Tip").font(.headline)
            switch tipJar.state {
            case .loading:
                ProgressView().frame(maxWidth: .infinity).padding()
            case .unavailable:
                Text("Tips will be available once Sift is on the App Store. Thanks for thinking of it!")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            case .loaded:
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(tipJar.products) { product in
                        TipButton(
                            product: product,
                            isPurchasing: tipJar.purchasingID == product.id
                        ) {
                            Task { await tipJar.tip(product, using: purchase) }
                        }
                        .disabled(tipJar.purchasingID != nil)
                    }
                }
            }
            if tipJar.tipCount > 0 {
                Label("You've tipped \(tipJar.tipCount) time\(tipJar.tipCount == 1 ? "" : "s"). You're awesome!", systemImage: "heart.fill")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.pink)
            }
            Text("Tips are one-time and optional. They don't unlock anything; Sift is fully free either way.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .card()
    }

    private var infoCard: some View {
        VStack(spacing: 0) {
            InfoRow(title: "Version", value: appVersion)
            Divider()
            InfoRow(title: "Privacy", value: "No data collected")
            Divider()
            Button {
                requestReview()
            } label: {
                HStack {
                    Text("Rate Sift")
                    Spacer()
                    Image(systemName: "star.fill").foregroundStyle(.yellow)
                }
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .font(.subheadline)
        .card(verticalPadding: 4)
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}

private struct TipButton: View {
    let product: Product
    let isPurchasing: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text(TipJar.emoji(for: product.id)).font(.system(size: 34))
                Text(product.displayName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                ZStack {
                    Text(product.displayPrice).opacity(isPurchasing ? 0 : 1)
                    if isPurchasing { ProgressView().tint(.white) }
                }
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.accentColor))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(.tertiarySystemGroupedBackground))
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(product.displayName) tip, \(product.displayPrice)")
    }
}

private struct InfoRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).foregroundStyle(.secondary)
        }
        .padding(.vertical, 12)
    }
}

private struct ThanksOverlay: View {
    let onClose: () -> Void
    @State private var pop = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)
            VStack(spacing: 12) {
                Text("💜")
                    .font(.system(size: 64))
                    .scaleEffect(pop ? 1 : 0.4)
                Text("Thank you!").font(.title2.bold())
                Text("Your tip means a lot and helps keep Sift free and ad-free for everyone.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("You're welcome", action: onClose)
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 4)
            }
            .padding(24)
            .frame(maxWidth: 320)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(.systemBackground)))
            .shadow(radius: 20)
            .transition(.scale.combined(with: .opacity))
        }
        .sensoryFeedback(.success, trigger: pop)
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { pop = true }
        }
    }
}

private extension View {
    func card(verticalPadding: CGFloat = 16) -> some View {
        padding(.horizontal, 16)
            .padding(.vertical, verticalPadding)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
            )
    }
}
