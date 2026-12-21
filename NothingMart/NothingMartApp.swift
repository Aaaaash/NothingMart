import SwiftUI

@main
struct NothingMartApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var store = RegisterStore()

    var body: some Scene {
        WindowGroup {
            HomeShelfView(store: store)
                .preferredColorScheme(.light)
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        store.checkMidnightRollover()
                    }
                }
        }
    }
}
