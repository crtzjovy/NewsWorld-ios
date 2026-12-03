import SwiftUI

@main
struct NewsWorldApp: App {
    @StateObject private var store = NewsStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .tint(.orange)
                .task {
                    if store.isStale { await store.refresh() }
                }
                .onChange(of: scenePhase) { phase in
                    if phase == .active && store.isStale {
                        Task { await store.refresh() }
                    }
                }
        }
    }
}
