import SwiftUI

struct RootView: View {
    @Environment(PhotoLibrary.self) private var library

    var body: some View {
        if library.isAuthorized {
            HomeView()
        } else if library.status == .notDetermined {
            WelcomeView()
        } else {
            AccessDeniedView()
        }
    }
}

struct WelcomeView: View {
    @Environment(PhotoLibrary.self) private var library

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "rectangle.stack.fill")
                .font(.system(size: 72))
                .foregroundStyle(.tint)
            Text("Sift")
                .font(.largeTitle.bold())
            Text("Clean up your camera roll one swipe at a time.\nSwipe left to delete, right to keep.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Spacer()
            Button {
                Task { await library.requestAccess() }
            } label: {
                Text("Allow Photo Access").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            Text("Free, no ads, no account. Nothing leaves your phone, and nothing is deleted until you confirm.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
    }
}

struct AccessDeniedView: View {
    var body: some View {
        ContentUnavailableView {
            Label("Photo Access Needed", systemImage: "photo.badge.exclamationmark")
        } description: {
            Text("Sift needs access to your photo library. Turn it on in Settings.")
        } actions: {
            Button("Open Settings") { openAppSettings() }
                .buttonStyle(.borderedProminent)
        }
    }
}
