import SwiftUI

@main
struct SiftApp: App {
    @State private var library = PhotoLibrary()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(library)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background: library.decisions.saveNow()
            case .active: library.refreshStatus()
            default: break
            }
        }
    }
}
