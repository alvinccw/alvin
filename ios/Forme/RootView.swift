import SwiftUI

struct RootView: View {
    var model: AppModel

    var body: some View {
        Group {
            if model.profile == nil {
                OnboardingView(model: model)
            } else {
                TabView {
                    TodayView(model: model)
                        .tabItem { Label("Today", systemImage: "sun.max") }
                    HuntView(model: model)
                        .tabItem { Label("Hunt", systemImage: "tag") }
                    SavedView(model: model)
                        .tabItem { Label("Saved", systemImage: "bookmark") }
                    YouView(model: model)
                        .tabItem { Label("You", systemImage: "person") }
                }
            }
        }
        .background(FormeColor.paper)
    }
}
