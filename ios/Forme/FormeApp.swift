import SwiftUI

@main
struct FormeApp: App {
    @State private var model = AppModel()

    init() {
        FormeChrome.apply()
    }

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
                .tint(FormeColor.ink)
                .onAppear { FormeChrome.apply() }
        }
    }
}
