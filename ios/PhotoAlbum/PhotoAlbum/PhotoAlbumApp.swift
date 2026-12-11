import SwiftUI

@main
struct PhotoAlbumApp: App {
    @StateObject private var state = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
                .preferredColorScheme(.light)
                .tint(Palette.coral)
        }
    }
}
