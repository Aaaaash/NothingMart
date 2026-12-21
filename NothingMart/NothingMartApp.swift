import SwiftUI

@main
struct NothingMartApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var store = RegisterStore()
    @State private var proManager = ProStoreManager()

    var body: some Scene {
        WindowGroup {
            HomeShelfView(store: store, proManager: proManager)
                .preferredColorScheme(.light) // Paper-first editorial aesthetic; Pro dark skins manage their own canvas
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        store.checkMidnightRollover()
                    }
                }
        }
    }
}
