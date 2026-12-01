import SwiftUI

@main
struct PareApp: App {
    @State private var library = PhotoLibrary()
    @State private var tipJar = TipJar()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(library)
                .environment(tipJar)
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
