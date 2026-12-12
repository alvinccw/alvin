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
                        .tabItem { Label(L10n.text("Today", model.languageCode), systemImage: "sun.max") }
                    HuntView(model: model)
                        .tabItem { Label(L10n.text("Hunt", model.languageCode), systemImage: "tag") }
                    SavedView(model: model)
                        .tabItem { Label(L10n.text("Saved", model.languageCode), systemImage: "bookmark") }
                    YouView(model: model)
                        .tabItem { Label(L10n.text("You", model.languageCode), systemImage: "person") }
                }
                .tint(FormeColor.ink)
            }
        }
        .background(FormeColor.paper)
    }
}
